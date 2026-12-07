<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\DeliveryStatus;
use App\Enums\OrderItemStatus;
use App\Enums\OrderStatus;
use App\Enums\ProductStatus;
use App\Enums\ReviewStatus;
use App\Enums\ShopStatus;
use App\Http\Controllers\Controller;
use App\Models\Delivery;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Product;
use App\Models\Review;
use App\Models\Shop;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

/**
 * Tableau admin : chiffres d'un jour ou d'une période, travail en attente maintenant
 * et commandes en retard. Une seule requête légère pour la page d'accueil admin.
 *   ?date=2026-12-07              un jour (défaut : aujourd'hui)
 *   ?from=2026-12-01&to=2026-12-07  une période (366 jours au plus)
 */
class DashboardController extends Controller
{
    public function show(Request $request): array
    {
        $request->validate([
            'date' => ['nullable', 'date_format:Y-m-d'],
            'from' => ['nullable', 'date_format:Y-m-d', 'required_with:to'],
            'to' => ['nullable', 'date_format:Y-m-d', 'required_with:from', 'after_or_equal:from'],
        ]);

        $tz = config('kumpra.dashboard.timezone');
        if ($request->from) {
            $first = CarbonImmutable::parse($request->from, $tz);
            $last = CarbonImmutable::parse($request->to, $tz);
            if ($first->diffInDays($last) > 365) {
                throw ValidationException::withMessages(['to' => __('dashboard.range_too_long')]);
            }
        } else {
            $first = $last = $request->date ? CarbonImmutable::parse($request->date, $tz) : CarbonImmutable::now($tz);
        }
        // bornes des jours locaux, converties en UTC (l'heure stockée en base)
        $from = $first->startOfDay()->utc();
        $to = $last->endOfDay()->utc();

        [$unit, $series] = $this->series($first, $last, $tz);

        return ['data' => [
            'date' => $last->toDateString(),
            'from' => $first->toDateString(),
            'to' => $last->toDateString(),
            'today' => $this->today($from, $to),
            'now' => $this->now(),
            'late' => $this->late(),
            'series_unit' => $unit,
            'week' => $series,
        ]];
    }

    /** Commandes passées et livraisons faites dans la période. */
    private function today(CarbonImmutable $from, CarbonImmutable $to): array
    {
        $orders = Order::whereBetween('created_at', [$from, $to]);
        $kept = (clone $orders)->where('status', '!=', OrderStatus::Cancelled);
        $delivered = Delivery::where('status', DeliveryStatus::Delivered)->whereBetween('delivered_at', [$from, $to]);

        return [
            'orders' => (clone $orders)->count(),
            'cancelled' => (clone $orders)->where('status', OrderStatus::Cancelled)->count(),
            'sales' => (int) (clone $kept)->sum('subtotal'),
            'delivery_fees' => (int) (clone $kept)->sum('delivery_fee'),
            'commission' => (int) OrderItem::where('status', '!=', OrderItemStatus::Cancelled)
                ->whereHas('order', fn ($q) => $q->whereBetween('created_at', [$from, $to])->where('status', '!=', OrderStatus::Cancelled))
                ->sum('commission_amount'),
            'delivered' => (clone $delivered)->count(),
            'failed' => Delivery::where('status', DeliveryStatus::Failed)->whereBetween('updated_at', [$from, $to])->count(),
            'cash_collected' => (int) (clone $delivered)->sum('cash_collected'),
        ];
    }

    /** Ce qui attend une action, quelle que soit la date. */
    private function now(): array
    {
        return [
            'waiting_seller' => Order::where('status', OrderStatus::Pending)->count(),
            'to_assign' => Order::where('status', OrderStatus::Confirmed)->count(),
            'on_the_way' => Delivery::whereIn('status', [DeliveryStatus::Assigned, DeliveryStatus::PickedUp])->count(),
            'cash_in_hand' => (int) Delivery::where('status', DeliveryStatus::Delivered)->whereNull('cash_reconciled_at')->sum('cash_collected'),
            'pending_shops' => Shop::where('status', ShopStatus::Pending)->count(),
            'pending_products' => Product::where('status', ProductStatus::PendingReview)->count(),
            'low_reviews' => Review::where('status', ReviewStatus::Published)->where('rating', '<=', 2)
                ->where('created_at', '>=', now()->subDays(7))->count(),
        ];
    }

    /** Les 10 commandes les plus en retard, avec la raison du retard. */
    private function late(): array
    {
        $cfg = config('kumpra.dashboard');
        $rows = collect();

        Order::where('status', OrderStatus::Pending)->where('created_at', '<=', now()->subMinutes($cfg['late_seller_minutes']))
            ->oldest('created_at')->limit(10)->get(['id', 'reference', 'status', 'total', 'created_at'])
            ->each(fn (Order $o) => $rows->push($this->lateRow($o, 'seller', $o->created_at)));

        Order::where('status', OrderStatus::Confirmed)->where('updated_at', '<=', now()->subMinutes($cfg['late_assign_minutes']))
            ->oldest('updated_at')->limit(10)->get(['id', 'reference', 'status', 'total', 'updated_at'])
            ->each(fn (Order $o) => $rows->push($this->lateRow($o, 'assign', $o->updated_at)));

        Delivery::with('order:id,reference,status,total')->where('status', DeliveryStatus::PickedUp)
            ->where('picked_up_at', '<=', now()->subMinutes($cfg['late_delivery_minutes']))
            ->oldest('picked_up_at')->limit(10)->get()
            ->each(fn (Delivery $d) => $rows->push($this->lateRow($d->order, 'delivery', $d->picked_up_at)));

        return $rows->sortByDesc('minutes')->take(10)->values()->all();
    }

    private function lateRow(Order $order, string $reason, $since): array
    {
        return [
            'order_id' => $order->id,
            'reference' => $order->reference,
            'status' => $order->status->value,
            'total' => $order->total,
            'reason' => $reason,
            'since' => $since->toIso8601String(),
            'minutes' => (int) $since->diffInMinutes(now()),
        ];
    }

    /**
     * Commandes et ventes pour le graphique : les 7 derniers jours pour un seul jour,
     * chaque jour d'une période jusqu'à 62 jours, chaque mois au-delà.
     *
     * @return array{0: string, 1: array<int, array{date: string, orders: int, sales: int}>}
     */
    private function series(CarbonImmutable $first, CarbonImmutable $last, string $tz): array
    {
        if ($first->isSameDay($last)) {
            $first = $last->subDays(6);
        }
        $unit = $first->diffInDays($last) > 61 ? 'month' : 'day';
        $keyOf = fn (CarbonImmutable $d) => $unit === 'month' ? $d->format('Y-m') : $d->toDateString();

        $buckets = collect();
        for ($d = $unit === 'month' ? $first->startOfMonth() : $first->startOfDay(); $d->lessThanOrEqualTo($last); $d = $unit === 'month' ? $d->addMonth() : $d->addDay()) {
            $buckets[$keyOf($d)] = ['orders' => 0, 'sales' => 0];
        }

        Order::whereBetween('created_at', [$first->startOfDay()->utc(), $last->endOfDay()->utc()])
            ->where('status', '!=', OrderStatus::Cancelled)
            ->get(['created_at', 'subtotal'])
            ->each(function (Order $o) use (&$buckets, $keyOf) {
                $key = $keyOf(CarbonImmutable::instance($o->created_at)->setTimezone(config('kumpra.dashboard.timezone')));
                if ($buckets->has($key)) {
                    $row = $buckets[$key];
                    $buckets[$key] = ['orders' => $row['orders'] + 1, 'sales' => $row['sales'] + $o->subtotal];
                }
            });

        return [$unit, $buckets->map(fn ($row, $date) => ['date' => $date, ...$row])->values()->all()];
    }
}
