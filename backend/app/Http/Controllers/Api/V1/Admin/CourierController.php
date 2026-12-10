<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\DeliveryStatus;
use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Models\Delivery;
use App\Models\User;
use Illuminate\Support\Collection;

/** Dashboard admin : suivi des livreurs (charge en cours, zones, caisse, historique). */
class CourierController extends Controller
{
    private const ACTIVE = [DeliveryStatus::Assigned, DeliveryStatus::PickedUp];

    /** Liste des livreurs actifs, les plus chargés d'abord. */
    public function index(): array
    {
        $couriers = User::where('role', UserRole::Courier)->where('is_active', true)->get();
        $active = $this->activeDeliveries($couriers->pluck('id'))->groupBy('courier_id');
        $today = now()->startOfDay();

        return $couriers->map(function (User $courier) use ($active, $today) {
            $mine = $active->get($courier->id, collect());

            return [
                ...(new UserResource($courier))->resolve(),
                'active_deliveries' => $mine->count(),
                'zones' => $mine->pluck('order.delivery_neighborhood')->countBy()->sortDesc()->keys()->values()->all(),
                'to_collect' => (int) $mine->sum('cash_to_collect'),
                'delivered_today' => $courier->deliveries()->where('status', DeliveryStatus::Delivered)->where('delivered_at', '>=', $today)->count(),
                'cash_in_hand' => $this->cashInHand($courier),
                'last_activity_at' => $courier->deliveries()->max('updated_at'),
            ];
        })->sortByDesc('active_deliveries')->values()->all();
    }

    /** Fiche d'un livreur : chiffres, courses en cours avec zone et repère, historique récent. */
    public function show(User $courier): array
    {
        abort_unless($courier->role === UserRole::Courier, 404);

        $active = $this->activeDeliveries(collect([$courier->id]));
        $done = $courier->deliveries()->with('order:id,reference,delivery_neighborhood,delivery_landmark,total')
            ->whereIn('status', [DeliveryStatus::Delivered, DeliveryStatus::Failed])
            ->latest('updated_at')->limit(30)->get();
        $since30 = $courier->deliveries()->where('status', DeliveryStatus::Delivered)
            ->where('delivered_at', '>=', now()->subDays(30))->whereNotNull('assigned_at')->get(['assigned_at', 'delivered_at']);
        $count = fn (DeliveryStatus $s, $from = null) => $courier->deliveries()->where('status', $s)
            ->when($from, fn ($q) => $q->where($s === DeliveryStatus::Delivered ? 'delivered_at' : 'updated_at', '>=', $from))->count();

        return ['data' => [
            ...(new UserResource($courier))->resolve(),
            'is_active' => (bool) $courier->is_active,
            'stats' => [
                'active' => $active->count(),
                'to_collect' => (int) $active->sum('cash_to_collect'),
                'cash_in_hand' => $this->cashInHand($courier),
                'delivered_today' => $count(DeliveryStatus::Delivered, now()->startOfDay()),
                'delivered_7d' => $count(DeliveryStatus::Delivered, now()->subDays(7)),
                'delivered_total' => $count(DeliveryStatus::Delivered),
                'failed_total' => $count(DeliveryStatus::Failed),
                // durée moyenne entre l'affectation et la remise, sur 30 jours
                'avg_minutes' => $since30->isEmpty() ? null
                    : (int) round($since30->avg(fn (Delivery $d) => $d->assigned_at->diffInMinutes($d->delivered_at))),
            ],
            'zones' => $active->pluck('order.delivery_neighborhood')->countBy()->sortDesc()
                ->map(fn ($n, $zone) => ['neighborhood' => $zone, 'count' => $n])->values()->all(),
            'active' => $active->map(fn (Delivery $d) => [
                'id' => $d->id,
                'reference' => $d->order->reference,
                'status' => $d->status->value,
                'neighborhood' => $d->order->delivery_neighborhood,
                'landmark' => $d->order->delivery_landmark,
                'phone' => $d->order->delivery_phone,
                'latitude' => (float) $d->order->delivery_latitude,
                'longitude' => (float) $d->order->delivery_longitude,
                'payment_method' => $d->order->payment_method,
                'cash_to_collect' => $d->cash_to_collect,
                'shops' => $d->order->items->pluck('shop.name')->unique()->values()->all(),
                'assigned_at' => $d->assigned_at,
                'picked_up_at' => $d->picked_up_at,
            ])->values()->all(),
            'history' => $done->map(fn (Delivery $d) => [
                'id' => $d->id,
                'reference' => $d->order->reference,
                'status' => $d->status->value,
                'neighborhood' => $d->order->delivery_neighborhood,
                'cash_to_collect' => $d->cash_to_collect,
                'cash_collected' => $d->cash_collected,
                'reconciled_at' => $d->cash_reconciled_at,
                'failure_reason' => $d->failure_reason,
                'at' => $d->delivered_at ?? $d->updated_at,
            ])->values()->all(),
        ]];
    }

    /** Courses affectées ou récupérées, avec la commande et les boutiques, les plus anciennes d'abord. */
    private function activeDeliveries(Collection $courierIds): Collection
    {
        return Delivery::with(['order.items.shop:id,name'])
            ->whereIn('courier_id', $courierIds)->whereIn('status', self::ACTIVE)
            ->orderBy('assigned_at')->get();
    }

    private function cashInHand(User $courier): int
    {
        return (int) $courier->deliveries()->where('status', DeliveryStatus::Delivered)->whereNull('cash_reconciled_at')->sum('cash_collected');
    }
}
