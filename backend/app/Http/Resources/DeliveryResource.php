<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** Course vue par le livreur ou l'admin. @mixin \App\Models\Delivery */
class DeliveryResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $order = $this->order;

        return [
            'id' => $this->id,
            'status' => $this->status,
            'order_reference' => $order->reference,
            'order_status' => $order->status,
            'cash_to_collect' => $this->cash_to_collect,
            'cash_collected' => $this->cash_collected,
            'cash_reconciled_at' => $this->cash_reconciled_at,
            'currency' => 'XOF',
            'customer' => [
                'name' => $order->customer?->name,
                'phone' => $order->delivery_phone,
            ],
            'destination' => [
                'neighborhood' => $order->delivery_neighborhood,
                'landmark' => $order->delivery_landmark,
                'latitude' => (float) $order->delivery_latitude,
                'longitude' => (float) $order->delivery_longitude,
                // lien direct vers la navigation GPS
                'maps_url' => sprintf('https://www.google.com/maps/dir/?api=1&destination=%s,%s', $order->delivery_latitude, $order->delivery_longitude),
            ],
            'pickups' => $order->items->groupBy('shop_id')->map(fn ($items) => [
                'shop' => $items->first()->shop->name,
                'phone' => $items->first()->shop->phone,
                'neighborhood' => $items->first()->shop->neighborhood,
                'items' => $items->map->only(['product_name', 'variant_attributes', 'quantity', 'status'])->values(),
            ])->values(),
            'notes' => $order->notes,
            'courier' => $this->courier ? ['id' => $this->courier->id, 'name' => $this->courier->name, 'phone' => $this->courier->phone] : null,
            'failure_reason' => $this->failure_reason,
            // preuve de remise : true code juste, false code faux, null sans code (jamais le code lui-même)
            'code_confirmed' => $this->code_confirmed,
            'assigned_at' => $this->assigned_at,
            'picked_up_at' => $this->picked_up_at,
            'delivered_at' => $this->delivered_at,
        ];
    }
}
