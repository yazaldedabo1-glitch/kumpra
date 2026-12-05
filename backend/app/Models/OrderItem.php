<?php

namespace App\Models;

use App\Enums\OrderItemStatus;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasOne;

class OrderItem extends Model
{
    use HasFactory;

    protected $fillable = [
        'order_id',
        'shop_id',
        'product_variant_id',
        'product_name',
        'variant_attributes',
        'unit_price',
        'quantity',
        'line_total',
        'commission_amount',
        'status',
        'payout_id',
    ];

    protected function casts(): array
    {
        return [
            'variant_attributes' => 'array',
            'status' => OrderItemStatus::class,
            'unit_price' => 'integer',
            'quantity' => 'integer',
            'line_total' => 'integer',
            'commission_amount' => 'integer',
        ];
    }

    public function order(): BelongsTo
    {
        return $this->belongsTo(Order::class);
    }

    public function shop(): BelongsTo
    {
        return $this->belongsTo(Shop::class);
    }

    public function variant(): BelongsTo
    {
        return $this->belongsTo(ProductVariant::class, 'product_variant_id');
    }

    public function payout(): BelongsTo
    {
        return $this->belongsTo(Payout::class);
    }

    public function review(): HasOne
    {
        return $this->hasOne(Review::class);
    }
}
