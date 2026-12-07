<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\DeliveryStatus;
use App\Enums\OrderItemStatus;
use App\Enums\PaymentMethod;
use App\Enums\PayoutStatus;
use App\Http\Controllers\Controller;
use Illuminate\Database\Query\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

/**
 * Dashboard admin : rapports financiers filtrables (ventes, caisse des livreurs, reversements).
 * Montants en XOF entiers. Le site web en tire aussi l'export CSV (toutes les pages).
 */
class ReportController extends Controller
{
    public const TYPES = ['sales', 'deliveries', 'payouts'];

    public function show(Request $request, string $type): JsonResponse
    {
        abort_unless(in_array($type, self::TYPES, true), 404);

        $filters = $request->validate([
            'from' => ['nullable', 'date_format:Y-m-d'],
            'to' => ['nullable', 'date_format:Y-m-d', 'after_or_equal:from'],
            'shop_id' => ['nullable', 'integer'],
            'courier_id' => ['nullable', 'integer'],
            'payment_method' => ['nullable', Rule::enum(PaymentMethod::class)],
            'status' => ['nullable', 'string', 'max:20'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:500'],
        ]);

        [$query, $summary] = match ($type) {
            'sales' => $this->sales($filters),
            'deliveries' => $this->deliveries($filters),
            'payouts' => $this->payouts($filters),
        };

        $page = $query->paginate($request->integer('per_page', 50));

        return response()->json([
            'type' => $type,
            'filters' => $filters,
            'summary' => $summary,
            'data' => collect($page->items())->map(fn ($row) => (array) $row)->all(),
            'meta' => ['current_page' => $page->currentPage(), 'last_page' => $page->lastPage(), 'total' => $page->total()],
        ]);
    }

    private function checkStatus(bool $invalid): void
    {
        if ($invalid) {
            throw ValidationException::withMessages(['status' => __('validation.in', ['attribute' => 'status'])]);
        }
    }

    /** Filtre de période sur une colonne date-heure (bornes incluses, jours entiers). */
    private function period(Builder $q, string $column, array $f): Builder
    {
        return $q
            ->when($f['from'] ?? null, fn ($q, $from) => $q->where($column, '>=', $from.' 00:00:00'))
            ->when($f['to'] ?? null, fn ($q, $to) => $q->where($column, '<=', $to.' 23:59:59'));
    }

    /** Ventes : une ligne par article vendu (découpage par boutique). Sans statut, les articles annulés sont exclus. */
    private function sales(array $f): array
    {
        $status = $f['status'] ?? null;
        $this->checkStatus($status && $status !== 'all' && ! OrderItemStatus::tryFrom($status));

        $base = $this->period(DB::table('order_items as i')->join('orders as o', 'o.id', '=', 'i.order_id'), 'o.created_at', $f)
            ->when($f['shop_id'] ?? null, fn ($q, $id) => $q->where('i.shop_id', $id))
            ->when($f['payment_method'] ?? null, fn ($q, $m) => $q->where('o.payment_method', $m))
            ->when($f['courier_id'] ?? null, fn ($q, $id) => $q->whereExists(fn ($s) => $s->from('deliveries')
                ->whereColumn('deliveries.order_id', 'o.id')->where('deliveries.courier_id', $id)))
            ->when(
                $status === null,
                fn ($q) => $q->where('i.status', '!=', OrderItemStatus::Cancelled->value),
                fn ($q) => $status === 'all' ? $q : $q->where('i.status', $status),
            );

        $totals = (clone $base)->selectRaw('count(*) as items, count(distinct o.id) as orders, coalesce(sum(i.line_total),0) as gross, coalesce(sum(i.commission_amount),0) as commission')->first();
        $fees = (int) DB::table('orders')->whereIn('id', (clone $base)->select('o.id'))->sum('delivery_fee');

        $rows = (clone $base)
            ->join('shops as s', 's.id', '=', 'i.shop_id')
            ->leftJoin('deliveries as d', 'd.order_id', '=', 'o.id')
            ->leftJoin('users as c', 'c.id', '=', 'd.courier_id')
            ->select([
                'o.created_at as date', 'o.reference', 's.name as shop', 'i.product_name as product', 'i.quantity',
                'i.unit_price', 'i.line_total', 'i.commission_amount as commission',
                DB::raw('(i.line_total - i.commission_amount) as seller_net'),
                'i.status', 'o.payment_method',
                DB::raw('(select p.status from payments p where p.order_id = o.id order by p.id desc limit 1) as payment_status'),
                DB::raw('coalesce(c.name, c.phone) as courier'),
            ])
            ->orderByDesc('o.created_at')->orderByDesc('i.id');

        return [$rows, [
            'orders' => (int) $totals->orders,
            'items' => (int) $totals->items,
            'gross' => (int) $totals->gross,
            'commission' => (int) $totals->commission,
            'seller_net' => (int) $totals->gross - (int) $totals->commission,
            'delivery_fees' => $fees,
            'kumpra_revenue' => (int) $totals->commission + $fees,
        ]];
    }

    /** Caisse des livreurs : une ligne par livraison, montant à encaisser, encaissé, rapproché. */
    private function deliveries(array $f): array
    {
        $status = $f['status'] ?? null;
        $this->checkStatus($status && ! DeliveryStatus::tryFrom($status));

        $base = $this->period(DB::table('deliveries as d')->join('orders as o', 'o.id', '=', 'd.order_id'), 'o.created_at', $f)
            ->when($f['courier_id'] ?? null, fn ($q, $id) => $q->where('d.courier_id', $id))
            ->when($f['payment_method'] ?? null, fn ($q, $m) => $q->where('o.payment_method', $m))
            ->when($f['shop_id'] ?? null, fn ($q, $id) => $q->whereExists(fn ($s) => $s->from('order_items')
                ->whereColumn('order_items.order_id', 'o.id')->where('order_items.shop_id', $id)))
            ->when($status, fn ($q, $s) => $q->where('d.status', $s));

        $t = (clone $base)->selectRaw('count(*) as deliveries,
            coalesce(sum(d.cash_to_collect),0) as to_collect,
            coalesce(sum(d.cash_collected),0) as collected,
            coalesce(sum(case when d.cash_reconciled_at is not null then d.cash_collected else 0 end),0) as reconciled')->first();

        $rows = (clone $base)
            ->leftJoin('users as c', 'c.id', '=', 'd.courier_id')
            ->select([
                'o.created_at as date', 'o.reference', DB::raw('coalesce(c.name, c.phone) as courier'), 'd.status',
                'o.payment_method', 'o.total as order_total', 'd.cash_to_collect', 'd.cash_collected',
                DB::raw('(case when d.cash_collected is null then null else d.cash_collected - d.cash_to_collect end) as difference'),
                'd.delivered_at', 'd.cash_reconciled_at as reconciled_at',
            ])
            ->orderByDesc('o.created_at');

        return [$rows, [
            'deliveries' => (int) $t->deliveries,
            'to_collect' => (int) $t->to_collect,
            'collected' => (int) $t->collected,
            'reconciled' => (int) $t->reconciled,
            'not_reconciled' => (int) $t->collected - (int) $t->reconciled,
        ]];
    }

    /** Reversements aux boutiques (créés dans la période). */
    private function payouts(array $f): array
    {
        $status = $f['status'] ?? null;
        $this->checkStatus($status && ! PayoutStatus::tryFrom($status));

        $base = $this->period(DB::table('payouts as p'), 'p.created_at', $f)
            ->when($f['shop_id'] ?? null, fn ($q, $id) => $q->where('p.shop_id', $id))
            ->when($status, fn ($q, $s) => $q->where('p.status', $s));

        $t = (clone $base)->selectRaw('count(*) as payouts, coalesce(sum(p.gross_amount),0) as gross,
            coalesce(sum(p.commission_amount),0) as commission, coalesce(sum(p.net_amount),0) as net,
            coalesce(sum(case when p.status = ? then p.net_amount else 0 end),0) as paid', [PayoutStatus::Paid->value])->first();

        $rows = (clone $base)
            ->join('shops as s', 's.id', '=', 'p.shop_id')
            ->select([
                'p.created_at as date', 's.name as shop', 'p.period_start', 'p.period_end', 'p.gross_amount as gross',
                'p.commission_amount as commission', 'p.net_amount as net', 'p.status', 'p.method', 'p.reference as payment_reference', 'p.paid_at',
            ])
            ->orderByDesc('p.created_at');

        return [$rows, [
            'payouts' => (int) $t->payouts,
            'gross' => (int) $t->gross,
            'commission' => (int) $t->commission,
            'net' => (int) $t->net,
            'paid' => (int) $t->paid,
            'to_pay' => (int) $t->net - (int) $t->paid,
        ]];
    }
}
