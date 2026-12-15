<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\DeliveryStatus;
use App\Http\Controllers\Controller;
use App\Models\Delivery;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

/**
 * Rapprochement du cash par livreur et par jour : ce que les clients devaient payer,
 * ce que le livreur déclare avoir encaissé, l'écart, et ce qui reste à recevoir.
 */
class CashController extends Controller
{
    public function daily(Request $request): JsonResponse
    {
        $data = $request->validate([
            'from' => ['nullable', 'date'],
            'to' => ['nullable', 'date'],
            'courier_id' => ['nullable', 'integer'],
        ]);
        $to = Carbon::parse($data['to'] ?? now())->endOfDay();
        $from = Carbon::parse($data['from'] ?? $to->copy()->subDays(13))->startOfDay();

        $rows = Delivery::query()
            ->where('status', DeliveryStatus::Delivered)
            ->whereBetween('delivered_at', [$from, $to])
            ->when($data['courier_id'] ?? null, fn ($q, $id) => $q->where('courier_id', $id))
            ->groupBy('courier_id', DB::raw('DATE(delivered_at)'))
            ->orderByDesc(DB::raw('DATE(delivered_at)'))
            ->orderBy('courier_id')
            ->get([
                'courier_id',
                DB::raw('DATE(delivered_at) as day'),
                DB::raw('COUNT(*) as deliveries'),
                DB::raw('SUM(cash_to_collect) as expected'),
                DB::raw('SUM(COALESCE(cash_collected, 0)) as collected'),
                DB::raw('SUM(CASE WHEN cash_reconciled_at IS NULL THEN 1 ELSE 0 END) as pending_deliveries'),
                DB::raw('SUM(CASE WHEN cash_reconciled_at IS NULL THEN COALESCE(cash_collected, 0) ELSE 0 END) as pending_amount'),
            ]);

        $couriers = User::whereIn('id', $rows->pluck('courier_id')->filter()->unique())->get(['id', 'name', 'phone'])->keyBy('id');

        return response()->json([
            'from' => $from->toDateString(),
            'to' => $to->toDateString(),
            'data' => $rows->map(fn ($r) => [
                'day' => (string) $r->day,
                'courier' => ($c = $couriers->get($r->courier_id)) ? ['id' => $c->id, 'name' => $c->name, 'phone' => $c->phone] : null,
                'deliveries' => (int) $r->deliveries,
                'expected' => (int) $r->expected,
                'collected' => (int) $r->collected,
                // négatif : il manque de l'argent ; positif : le livreur a encaissé plus que prévu
                'difference' => (int) $r->collected - (int) $r->expected,
                'pending_deliveries' => (int) $r->pending_deliveries,
                'pending_amount' => (int) $r->pending_amount,
            ])->values(),
        ]);
    }

    /** L'admin a reçu l'argent du livreur pour cette journée : toutes ses livraisons du jour sont rapprochées. */
    public function reconcileDay(Request $request): JsonResponse
    {
        $data = $request->validate([
            'courier_id' => ['required', 'integer', 'exists:users,id'],
            'day' => ['required', 'date_format:Y-m-d'],
        ]);
        $day = Carbon::parse($data['day']);

        $count = Delivery::where('courier_id', $data['courier_id'])
            ->where('status', DeliveryStatus::Delivered)
            ->whereNull('cash_reconciled_at')
            ->whereBetween('delivered_at', [$day->copy()->startOfDay(), $day->copy()->endOfDay()])
            ->update(['cash_reconciled_at' => now()]);

        return response()->json(['reconciled' => $count]);
    }
}
