<?php

namespace App\Services;

use App\Enums\DeliveryStatus;
use App\Enums\OrderItemStatus;
use App\Enums\OrderStatus;
use App\Enums\PaymentMethod;
use App\Enums\PaymentStatus;
use App\Enums\UserRole;
use App\Models\Delivery;
use App\Models\DeliveryZone;
use App\Models\Order;
use App\Models\Shop;
use App\Models\User;
use App\Services\Notifications\Notifier;
use Carbon\CarbonInterface;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Cycle de vie d'une commande après sa création :
 * vendeurs (confirmé, prêt) → admin (affectation d'un livreur) → livreur (récupéré, livré ou échec) → admin (rapprochement du cash).
 */
class DeliveryService
{
    public function __construct(private Notifier $notifier) {}

    /** Le vendeur accepte ou déclare prêts ses articles d'une commande. */
    public function updateShopItems(Order $order, Shop $shop, OrderItemStatus $status): Order
    {
        $allowedFrom = match ($status) {
            OrderItemStatus::Confirmed => [OrderItemStatus::Pending],
            OrderItemStatus::Ready => [OrderItemStatus::Pending, OrderItemStatus::Confirmed],
            default => [],
        };

        $items = $order->items->where('shop_id', $shop->id);
        if ($items->isEmpty() || $items->contains(fn ($item) => ! in_array($item->status, $allowedFrom, true))
            || ! in_array($order->status, [OrderStatus::Pending, OrderStatus::Confirmed, OrderStatus::Preparing], true)) {
            $this->invalid($order);
        }

        $order->items()->where('shop_id', $shop->id)->update(['status' => $status]);
        $order->load('items');

        // tous les vendeurs ont accepté : la commande est confirmée
        $accepted = [OrderItemStatus::Confirmed, OrderItemStatus::Ready];
        if ($order->status === OrderStatus::Pending && $order->items->every(fn ($item) => in_array($item->status, $accepted, true))) {
            $order->update(['status' => OrderStatus::Confirmed]);
            $this->notify($order->customer, 'orders.sms_confirmed', ['reference' => $order->reference]);
        }

        return $order;
    }

    /** L'admin confie la commande à un livreur (aussi après un échec de livraison). */
    public function assign(Order $order, User $courier): Delivery
    {
        if ($courier->role !== UserRole::Courier || ! $courier->is_active) {
            throw ValidationException::withMessages(['courier_id' => __('delivery.not_a_courier')]);
        }
        if (! in_array($order->status, [OrderStatus::Confirmed, OrderStatus::Preparing], true)) {
            $this->invalid($order);
        }
        // une commande Orange Money ne part qu'une fois payée
        if ($order->payment_method === PaymentMethod::OrangeMoney && ! $order->payments()->where('status', PaymentStatus::Paid)->exists()) {
            throw ValidationException::withMessages(['order' => __('orders.payment_pending')]);
        }

        return DB::transaction(function () use ($order, $courier) {
            $delivery = $order->deliveries()->latest('id')->first();

            if (! $delivery || $delivery->status === DeliveryStatus::Failed) {
                $delivery = $order->deliveries()->create([
                    'cash_to_collect' => $order->payment_method === PaymentMethod::CashOnDelivery ? $order->total : 0,
                    'delivery_code' => self::newCode(),
                ]);
            } elseif (! in_array($delivery->status, [DeliveryStatus::Pending, DeliveryStatus::Assigned], true)) {
                $this->invalid($order);
            }

            $delivery->update(['courier_id' => $courier->id, 'status' => DeliveryStatus::Assigned, 'assigned_at' => now()]);
            $order->update(['status' => OrderStatus::Preparing]);

            // le livreur est prévenu dans son app seulement (pas de SMS payant pour l'équipe)
            $this->notifier->send($courier->phone, $courier->locale, 'delivery.push_courier_assigned', [
                'reference' => $order->reference,
                'neighborhood' => $order->delivery_neighborhood,
            ], only: ['push']);

            return $delivery;
        });
    }

    /** Le livreur a récupéré les articles chez les vendeurs : la commande est en route. */
    public function pickUp(Delivery $delivery, ?CarbonInterface $at = null): Delivery
    {
        $this->ensureStatus($delivery, [DeliveryStatus::Assigned]);
        $at = $this->clampTime($at, $delivery->assigned_at);

        DB::transaction(function () use ($delivery, $at) {
            $delivery->update(['status' => DeliveryStatus::PickedUp, 'picked_up_at' => $at]);
            // colis récupéré : l'arrivée dépend maintenant du trajet à moto vers le quartier
            $ride = DeliveryZone::estimateFor($delivery->order->delivery_neighborhood)['ride'];
            $delivery->order->update([
                'status' => OrderStatus::OutForDelivery,
                'eta_from' => $at->copy()->addMinutes(max(5, $ride - 10)),
                'eta_to' => $at->copy()->addMinutes($ride + 15),
            ]);
        });

        // course créée avant les codes de remise : on en donne un maintenant
        if ($delivery->delivery_code === null) {
            $delivery->update(['delivery_code' => self::newCode()]);
        }

        $this->notify($delivery->order->customer, 'delivery.sms_on_the_way', [
            'reference' => $delivery->order->reference,
            'courier' => $delivery->courier->name ?? '',
            'phone' => $delivery->courier->phone,
            'code' => $delivery->delivery_code,
        ]);

        return $delivery;
    }

    /**
     * Livraison faite ; le livreur déclare le cash reçu (comparé au montant attendu lors du rapprochement)
     * et le code donné par le client. Un code faux ou absent ne bloque pas la livraison (l'app peut
     * l'envoyer plus tard, hors ligne) : il est signalé à l'admin.
     */
    public function deliver(Delivery $delivery, int $cashCollected, ?CarbonInterface $at = null, ?string $code = null): Delivery
    {
        $this->ensureStatus($delivery, [DeliveryStatus::PickedUp]);
        $at = $this->clampTime($at, $delivery->picked_up_at ?? $delivery->assigned_at);
        $code = $code === null ? '' : preg_replace('/\D/', '', $code);

        DB::transaction(function () use ($delivery, $cashCollected, $at, $code) {
            $order = $delivery->order;
            $delivery->update([
                'status' => DeliveryStatus::Delivered,
                'delivered_at' => $at,
                'cash_collected' => $cashCollected,
                'code_confirmed' => $code === '' || $delivery->delivery_code === null ? null : hash_equals($delivery->delivery_code, $code),
            ]);
            $order->items()->where('status', '!=', OrderItemStatus::Cancelled)->update(['status' => OrderItemStatus::Delivered]);
            $order->update(['status' => OrderStatus::Delivered]);

            if ($delivery->cash_to_collect > 0) {
                $order->payments()->where('status', PaymentStatus::Pending)->update([
                    'status' => PaymentStatus::Paid,
                    'paid_at' => $at,
                ]);
            }
        });

        $this->notify($delivery->order->customer, 'delivery.sms_delivered', ['reference' => $delivery->order->reference]);

        return $delivery;
    }

    /** Client absent, injoignable, refus… : la commande revient à l'admin pour une nouvelle tentative. */
    public function fail(Delivery $delivery, string $reason): Delivery
    {
        $this->ensureStatus($delivery, [DeliveryStatus::Assigned, DeliveryStatus::PickedUp]);

        DB::transaction(function () use ($delivery, $reason) {
            $delivery->update(['status' => DeliveryStatus::Failed, 'failure_reason' => $reason]);
            $delivery->order->update(['status' => OrderStatus::Confirmed]);
        });

        $this->notify($delivery->order->customer, 'delivery.sms_failed', ['reference' => $delivery->order->reference]);

        return $delivery;
    }

    /** L'admin confirme avoir reçu du livreur le cash de ces livraisons. */
    public function reconcile(Delivery $delivery): Delivery
    {
        $this->ensureStatus($delivery, [DeliveryStatus::Delivered]);
        if ($delivery->cash_reconciled_at) {
            throw ValidationException::withMessages(['delivery' => __('delivery.already_reconciled')]);
        }

        $delivery->update(['cash_reconciled_at' => now()]);

        return $delivery;
    }

    /** @param  array<int, DeliveryStatus>  $allowed */
    /** Code de remise à 4 chiffres (0000 à 9999). */
    public static function newCode(): string
    {
        return str_pad((string) random_int(0, 9999), 4, '0', STR_PAD_LEFT);
    }

    private function ensureStatus(Delivery $delivery, array $allowed): void
    {
        if (! in_array($delivery->status, $allowed, true)) {
            throw ValidationException::withMessages([
                'status' => __('delivery.invalid_transition', ['status' => $delivery->status->value]),
            ]);
        }
    }

    private function invalid(Order $order): never
    {
        throw ValidationException::withMessages([
            'status' => __('delivery.invalid_order_status', ['status' => $order->status->value]),
        ]);
    }

    private function notify(?User $user, string $key, array $params): void
    {
        if (! $user) {
            return;
        }

        $this->notifier->send($user->phone, $user->locale, $key, $params);
    }

    /**
     * Heure réelle d'une action faite hors ligne par le livreur (envoyée plus tard par l'app).
     * Jamais dans le futur, ni avant l'étape précédente ; sans heure : maintenant.
     */
    private function clampTime(?CarbonInterface $at, ?CarbonInterface $notBefore): CarbonInterface
    {
        $now = now();
        if ($at === null || $at->greaterThan($now)) {
            return $now;
        }

        return $notBefore !== null && $at->lessThan($notBefore) ? $notBefore : $at;
    }
}
