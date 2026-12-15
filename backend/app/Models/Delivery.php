<?php

namespace App\Models;

use App\Enums\DeliveryStatus;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Delivery extends Model
{
    use HasFactory;

    protected $fillable = [
        'order_id',
        'courier_id',
        'status',
        'cash_to_collect',
        'cash_collected',
        'cash_reconciled_at',
        'assigned_at',
        'picked_up_at',
        'delivered_at',
        'failure_reason',
        'delivery_code',
        'code_confirmed',
    ];

    /** Le code n'est jamais envoyé au livreur : seul le client le connaît. */
    protected $hidden = ['delivery_code'];

    protected function casts(): array
    {
        return [
            'status' => DeliveryStatus::class,
            'cash_to_collect' => 'integer',
            'cash_collected' => 'integer',
            'cash_reconciled_at' => 'datetime',
            'assigned_at' => 'datetime',
            'picked_up_at' => 'datetime',
            'delivered_at' => 'datetime',
            'code_confirmed' => 'boolean',
        ];
    }

    public function order(): BelongsTo
    {
        return $this->belongsTo(Order::class);
    }

    public function courier(): BelongsTo
    {
        return $this->belongsTo(User::class, 'courier_id');
    }
}
