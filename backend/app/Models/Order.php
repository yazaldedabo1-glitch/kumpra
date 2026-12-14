<?php

namespace App\Models;

use App\Enums\OrderStatus;
use App\Enums\PaymentMethod;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Collection;

class Order extends Model
{
    use HasFactory;

    protected $fillable = [
        'reference',
        'idempotency_key',
        'user_id',
        'address_id',
        'delivery_neighborhood',
        'delivery_landmark',
        'delivery_latitude',
        'delivery_longitude',
        'delivery_phone',
        'status',
        'payment_method',
        'subtotal',
        'delivery_fee',
        'eta_from',
        'eta_to',
        'total',
        'notes',
        'cancelled_at',
        'cancellation_reason',
    ];

    protected function casts(): array
    {
        return [
            'status' => OrderStatus::class,
            'payment_method' => PaymentMethod::class,
            'delivery_latitude' => 'decimal:7',
            'delivery_longitude' => 'decimal:7',
            'subtotal' => 'integer',
            'delivery_fee' => 'integer',
            'eta_from' => 'datetime',
            'eta_to' => 'datetime',
            'total' => 'integer',
            'cancelled_at' => 'datetime',
        ];
    }

    public function customer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function address(): BelongsTo
    {
        return $this->belongsTo(Address::class);
    }

    public function items(): HasMany
    {
        return $this->hasMany(OrderItem::class);
    }

    public function deliveries(): HasMany
    {
        return $this->hasMany(Delivery::class);
    }

    public function payments(): HasMany
    {
        return $this->hasMany(Payment::class);
    }

    /** Articles regroupés par boutique (découpage de la commande par vendeur). */
    public function itemsByShop(): Collection
    {
        return $this->items->groupBy('shop_id');
    }

    public function getRouteKeyName(): string
    {
        return 'reference';
    }

    public function isCancellable(): bool
    {
        return in_array($this->status, [OrderStatus::Pending, OrderStatus::Confirmed], true);
    }
}
