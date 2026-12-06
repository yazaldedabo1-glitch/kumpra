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

/**
 * Tableau admin du jour : chiffres de la journée, travail en attente maintenant
 * et commandes en retard. Une seule requête légère pour la page d'accueil admin.
 */
class DashboardController extends Controller
{
    public function show(Request $request): array
    {
        $request->validate(['date' => ['nullable', 'date_format:Y-m-d']]);

        $tz = config('kumpra.dashboard.timezone');
        $day = $request->date ? CarbonImmutable::parse($request->date, $tz) : CarbonImmutable::now($tz);
        // bornes du jour local, converties en UTC (l'heure stockée en base)
        $from = $day->startOfDay()->utc();
        $to = $day->endOfDay()->utc();

        return ['data' => [
            'date' => $day->toDateString(),
            'today' => $this->today($from, $to),
            'now' => $this->now(),
            'late' => $this->late(),
            'week' => $this->week($day, $tz),
        ]];
    }

    /** Commandes passées et livraisons faites dans la journée. */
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

    /** Commandes et ventes des 7 derniers jours (jusqu'au jour affiché). */
    private function week(CarbonImmutable $day, string $tz): array
    {
        $start = $day->subDays(6)->startOfDay();
        $days = collect(range(0, 6))->mapWithKeys(fn ($i) => [$start->addDays($i)->toDateString() => ['orders' => 0, 'sales' => 0]]);

        Order::whereBetween('created_at', [$start->utc(), $day->endOfDay()->utc()])
            ->where('status', '!=', OrderStatus::Cancelled)
            ->get(['created_at', 'subtotal'])
            ->each(function (Order $o) use (&$days, $tz) {
                $key = $o->created_at->copy()->setTimezone($tz)->toDateString();
                if ($days->has($key)) {
                    $row = $days[$key];
                    $days[$key] = ['orders' => $row['orders'] + 1, 'sales' => $row['sales'] + $o->subtotal];
                }
            });

        return $days->map(fn ($row, $date) => ['date' => $date, ...$row])->values()->all();
    }
}
