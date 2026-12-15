<?php

namespace App\Http\Resources;

use App\Enums\DeliveryStatus;
use App\Enums\OrderStatus;
use App\Enums\PaymentStatus;
use App\Models\Order;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Http\Resources\MissingValue;

/** @mixin Order */
class OrderResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $delivery = $this->whenLoaded('deliveries', fn () => $this->deliveries->sortByDesc('id')->first());

        return [
            'reference' => $this->reference,
            'status' => $this->status,
            'payment_method' => $this->payment_method,
            'payment' => $this->whenLoaded('payments', function () {
                $payment = $this->payments->sortByDesc('id')->first();
                if (! $payment) {
                    return null;
                }
                $pending = $payment->status === PaymentStatus::Pending;

                return [
                    'status' => $payment->status,
                    'amount' => $payment->amount,
                    // page Orange Money où le client confirme le paiement, tant qu'il n'est pas fait
                    'payment_url' => $pending ? ($payment->provider_payload['payment_url'] ?? null) : null,
                    'paid_at' => $payment->paid_at,
                ];
            }),
            'subtotal' => $this->subtotal,
            'delivery_fee' => $this->delivery_fee,
            'total' => $this->total,
            'currency' => 'XOF',
            // arrivée estimée (tant que la commande est en cours)
            'eta' => $this->when($this->eta_to !== null && in_array($this->status, [OrderStatus::Pending, OrderStatus::Confirmed, OrderStatus::Preparing, OrderStatus::OutForDelivery], true), fn () => [
                'from' => $this->eta_from,
                'to' => $this->eta_to,
            ]),
            'delivery_address' => [
                'neighborhood' => $this->delivery_neighborhood,
                'landmark' => $this->delivery_landmark,
                'latitude' => (float) $this->delivery_latitude,
                'longitude' => (float) $this->delivery_longitude,
                'phone' => $this->delivery_phone,
            ],
            'notes' => $this->notes,
            'shops' => $this->whenLoaded('items', fn () => $this->items->groupBy('shop_id')->map(fn ($items) => [
                'shop' => $items->first()->relationLoaded('shop') ? ['id' => $items->first()->shop->id, 'name' => $items->first()->shop->name] : ['id' => $items->first()->shop_id],
                'items' => $items->map(fn ($item) => [
                    'id' => $item->id,
                    'variant_id' => $item->product_variant_id,
                    'product_name' => $item->product_name,
                    // pour « Comprar de novo » ; null si le produit a été retiré
                    'product_slug' => $item->relationLoaded('variant') ? $item->variant?->product?->slug : null,
                    'attributes' => $item->variant_attributes,
                    'unit_price' => $item->unit_price,
                    'quantity' => $item->quantity,
                    'line_total' => $item->line_total,
                    'status' => $item->status,
                    // note donnée par le client (null : pas encore d'avis)
                    'review_rating' => $item->relationLoaded('review') ? $item->review?->rating : null,
                ])->values(),
            ])->values()),
            'delivery' => $this->when($delivery !== null && ! $delivery instanceof MissingValue, fn () => [
                'status' => $delivery->status,
                'cash_to_collect' => $delivery->cash_to_collect,
                'assigned_at' => $delivery->assigned_at,
                'picked_up_at' => $delivery->picked_up_at,
                'delivered_at' => $delivery->delivered_at,
                // Le client peut appeler son livreur, seulement tant que la course est en cours.
                'courier' => $this->when(
                    in_array($delivery->status, [DeliveryStatus::Assigned, DeliveryStatus::PickedUp], true) && $delivery->relationLoaded('courier') && $delivery->courier !== null,
                    fn () => ['name' => $delivery->courier->name, 'phone' => $delivery->courier->phone],
                ),
                // code de remise, montré au client seul tant que la course est en cours (il le donne au livreur)
                'code' => $this->when(
                    $request->is('api/v1/orders*') && in_array($delivery->status, [DeliveryStatus::Assigned, DeliveryStatus::PickedUp], true),
                    fn () => $delivery->delivery_code,
                ),
                'code_confirmed' => $delivery->code_confirmed,
            ]),
            'cancelled_at' => $this->cancelled_at,
            'cancellation_reason' => $this->cancellation_reason,
            'created_at' => $this->created_at,
        ];
    }
}
