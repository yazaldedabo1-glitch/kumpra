<?php

namespace App\Services;

use App\Enums\DeliveryStatus;
use App\Enums\OrderStatus;
use App\Enums\PaymentMethod;
use App\Enums\PaymentStatus;
use App\Models\Address;
use App\Models\DeliveryZone;
use App\Models\Order;
use App\Models\ProductVariant;
use App\Models\User;
use App\Services\Notifications\Notifier;
use App\Support\Geo;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

/** Transforme le panier en commande : vérifie les stocks, réserve, calcule les montants, prévient les vendeurs. */
class CheckoutService
{
    public function __construct(private CartService $carts, private Notifier $notifier) {}

    public function placeOrder(User $user, Address $address, PaymentMethod $method, ?string $notes, ?string $idempotencyKey): Order
    {
        if ($idempotencyKey && $existing = $user->orders()->where('idempotency_key', $idempotencyKey)->first()) {
            return $existing; // même requête renvoyée après une coupure réseau
        }

        if (! Geo::inDeliveryZone((float) $address->latitude, (float) $address->longitude)) {
            throw ValidationException::withMessages(['address_id' => __('orders.outside_delivery_zone')]);
        }

        $order = DB::transaction(function () use ($user, $address, $method, $notes, $idempotencyKey) {
            $cart = $this->carts->load($this->carts->cartFor($user));
            if ($cart->items->isEmpty()) {
                throw ValidationException::withMessages(['cart' => __('orders.cart_empty')]);
            }

            // verrouille les variantes pour que deux clients ne prennent pas le même dernier article
            $variants = ProductVariant::whereIn('id', $cart->items->pluck('product_variant_id'))
                ->lockForUpdate()
                ->with('product.shop')
                ->get()
                ->keyBy('id');

            $lines = [];
            foreach ($cart->items as $item) {
                $variant = $variants->get($item->product_variant_id);
                $item->setRelation('variant', $variant);
                if ($problem = $this->carts->problem($item)) {
                    throw ValidationException::withMessages([
                        'cart' => __('orders.cart_has_problems', ['product' => $variant?->product?->name ?? '?']),
                        'problem' => $problem,
                    ]);
                }
                $lines[] = [$variant, $item->quantity];
            }

            $subtotal = collect($lines)->sum(fn ($line) => $line[0]->price * $line[1]);
            $shopCount = collect($lines)->map(fn ($line) => $line[0]->product->shop_id)->unique()->count();
            $estimate = DeliveryZone::estimateFor($address->neighborhood);
            $deliveryFee = config('kumpra.delivery.base_fee') + ($shopCount - 1) * config('kumpra.delivery.extra_shop_fee');

            $order = $user->orders()->create([
                'reference' => $this->newReference(),
                'idempotency_key' => $idempotencyKey,
                'address_id' => $address->id,
                'delivery_neighborhood' => $address->neighborhood,
                'delivery_landmark' => $address->landmark,
                'delivery_latitude' => $address->latitude,
                'delivery_longitude' => $address->longitude,
                'delivery_phone' => $address->phone,
                'status' => OrderStatus::Pending,
                'payment_method' => $method,
                'subtotal' => $subtotal,
                'delivery_fee' => $deliveryFee,
                'total' => $subtotal + $deliveryFee,
                // fenêtre d'arrivée estimée selon le quartier (réglée par l'admin)
                'eta_from' => now()->addMinutes($estimate['min']),
                'eta_to' => now()->addMinutes($estimate['max']),
                'notes' => $notes,
            ]);

            foreach ($lines as [$variant, $quantity]) {
                $lineTotal = $variant->price * $quantity;
                $commissionBps = $variant->product->shop->commission_bps ?? config('kumpra.orders.default_commission_bps');

                $order->items()->create([
                    'shop_id' => $variant->product->shop_id,
                    'product_variant_id' => $variant->id,
                    'product_name' => $variant->product->name,
                    'variant_attributes' => $variant->attributes,
                    'unit_price' => $variant->price,
                    'quantity' => $quantity,
                    'line_total' => $lineTotal,
                    'commission_amount' => intdiv($lineTotal * $commissionBps, 10000),
                ]);

                $variant->decrement('stock', $quantity);
            }

            $order->payments()->create([
                'method' => $method,
                'status' => PaymentStatus::Pending,
                'amount' => $order->total,
            ]);

            $order->deliveries()->create([
                'status' => DeliveryStatus::Pending,
                'cash_to_collect' => $method === PaymentMethod::CashOnDelivery ? $order->total : 0,
                'delivery_code' => DeliveryService::newCode(),
            ]);

            $cart->items()->delete();

            return $order;
        });

        // Orange Money : les vendeurs sont prévenus une fois le paiement reçu (PaymentService)
        if ($method === PaymentMethod::CashOnDelivery) {
            $this->notifyPlaced($order);
        }

        return $order;
    }

    /** Annulation par le client tant que la commande n'est pas partie ; le stock est rendu. */
    public function cancel(Order $order, string $reason, bool $byAdmin = false): Order
    {
        $allowed = $order->isCancellable() || ($byAdmin && $order->status === OrderStatus::Preparing);
        if (! $allowed) {
            throw ValidationException::withMessages(['status' => __('orders.not_cancellable')]);
        }

        DB::transaction(function () use ($order, $reason) {
            foreach ($order->items as $item) {
                ProductVariant::withTrashed()->whereKey($item->product_variant_id)->increment('stock', $item->quantity);
            }
            $order->items()->update(['status' => 'cancelled']);
            $order->payments()->where('status', PaymentStatus::Pending)->update(['status' => PaymentStatus::Failed]);
            $order->deliveries()->whereNotIn('status', [DeliveryStatus::Failed])->update(['status' => DeliveryStatus::Failed, 'failure_reason' => 'cancelled']);
            $order->update([
                'status' => OrderStatus::Cancelled,
                'cancelled_at' => now(),
                'cancellation_reason' => $reason,
            ]);
        });

        // Le client qui annule lui-même le sait déjà ; sinon (admin, paiement refusé) on le prévient.
        $order->loadMissing(['customer', 'items.shop.owner']);
        if ($reason !== 'customer') {
            $this->notifier->send($order->customer?->phone, $order->customer?->locale, 'orders.sms_cancelled', ['reference' => $order->reference]);
        }
        // Les vendeurs arrêtent de préparer : seulement si la commande leur avait été annoncée (pas un Orange Money jamais payé).
        if (! str_starts_with($reason, 'payment_')) {
            foreach ($order->items->groupBy('shop_id') as $items) {
                $shop = $items->first()->shop;
                $this->notifier->send($shop->phone, $shop->owner?->locale, 'orders.sms_seller_cancelled', ['reference' => $order->reference]);
            }
        }

        return $order;
    }

    private function newReference(): string
    {
        do {
            // sans 0/O ni 1/I pour être dicté facilement au téléphone
            $reference = 'KP-'.collect(range(1, 6))->map(fn () => '23456789ABCDEFGHJKLMNPQRSTUVWXYZ'[random_int(0, 31)])->implode('');
        } while (Order::where('reference', $reference)->exists());

        return $reference;
    }

    /** SMS au client et à chaque vendeur concerné (avec l'alerte de stock bas) ; un échec d'envoi ne bloque pas la commande. */
    public function notifyPlaced(Order $order): void
    {
        $order->loadMissing(['customer', 'items.shop.owner']);
        $customerMessage = $order->payment_method === PaymentMethod::OrangeMoney ? 'orders.sms_placed_paid' : 'orders.sms_placed';

        $this->notifier->send($order->customer->phone, $order->customer->locale, $customerMessage, [
            'reference' => $order->reference,
            'total' => number_format($order->total, 0, ',', ' '),
        ]);

        foreach ($order->items->groupBy('shop_id') as $items) {
            $shop = $items->first()->shop;
            $this->notifier->send($shop->phone, $shop->owner->locale, 'orders.sms_seller_new_order', [
                'reference' => $order->reference,
                'count' => $items->sum('quantity'),
            ]);
        }

        $this->notifyLowStock($order);
    }

    /**
     * Vrai quand une vente fait passer le stock sous le seuil d'alerte (ou à zéro) : le vendeur n'est
     * prévenu qu'une fois, au passage du seuil, et de nouveau seulement après avoir réapprovisionné.
     */
    public static function crossesLowStock(int $before, int $after): bool
    {
        $threshold = (int) config('kumpra.orders.low_stock_threshold');

        return $threshold >= 0 && $before > $threshold && $after <= $threshold
            || $before > 0 && $after <= 0;
    }

    /** Prévient le vendeur des variantes que cette commande a fait passer sous le seuil (une fois les vendeurs prévenus de la vente). */
    private function notifyLowStock(Order $order): void
    {
        $order->loadMissing(['items.variant.product', 'items.shop.owner']);
        foreach ($order->items as $item) {
            $variant = $item->variant;
            if (! $variant || ! self::crossesLowStock($variant->stock + $item->quantity, $variant->stock)) {
                continue;
            }
            $shop = $item->shop;
            $attributes = collect($variant->attributes ?? [])->filter()->implode(' / ');
            $product = $variant->product->name.($attributes !== '' ? " ({$attributes})" : '');
            $key = $variant->stock <= 0 ? 'orders.sms_seller_out_of_stock' : 'orders.sms_seller_low_stock';
            $this->notifier->send($shop->phone, $shop->owner?->locale, $key, ['product' => $product, 'stock' => $variant->stock]);
        }
    }

    public static function idempotencyKeyFrom(?string $header): ?string
    {
        return $header ? Str::limit($header, 64, '') : null;
    }
}
