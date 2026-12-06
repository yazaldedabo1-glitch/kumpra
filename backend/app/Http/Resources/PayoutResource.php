<?php

namespace App\Http\Resources;

use App\Models\Payout;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin Payout */
class PayoutResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'shop' => $this->whenLoaded('shop', fn () => ['id' => $this->shop->id, 'name' => $this->shop->name, 'phone' => $this->shop->phone]),
            'period_start' => $this->period_start?->toDateString(),
            'period_end' => $this->period_end?->toDateString(),
            'gross_amount' => $this->gross_amount,
            'commission_amount' => $this->commission_amount,
            'net_amount' => $this->net_amount,
            'status' => $this->status->value,
            'method' => $this->method,
            'reference' => $this->reference,
            'paid_at' => $this->paid_at?->toIso8601String(),
            'items_count' => $this->whenCounted('orderItems'),
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
