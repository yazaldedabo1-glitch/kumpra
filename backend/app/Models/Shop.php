<?php

namespace App\Models;

use App\Enums\ShopStatus;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Database\Eloquent\SoftDeletes;

class Shop extends Model
{
    use HasFactory, SoftDeletes;

    protected $fillable = [
        'user_id',
        'name',
        'slug',
        'description',
        'phone',
        'whatsapp',
        'logo_path',
        'neighborhood',
        'status',
        'status_reason',
        'verified_at',
        'verified_by',
        'commission_bps',
    ];

    protected function casts(): array
    {
        return [
            'status' => ShopStatus::class,
            'verified_at' => 'datetime',
        ];
    }

    public function owner(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function verifier(): BelongsTo
    {
        return $this->belongsTo(User::class, 'verified_by');
    }

    /** Dossier d'identité du vendeur (pièce + selfie vidéo). */
    public function identity(): HasOne
    {
        return $this->hasOne(ShopIdentity::class);
    }

    /** Dernier contrat vendeur accepté (la version courante est exigée pour la validation). */
    public function agreement(): HasOne
    {
        return $this->hasOne(SellerAgreement::class)->latestOfMany('accepted_at');
    }

    public function agreements(): HasMany
    {
        return $this->hasMany(SellerAgreement::class);
    }

    public function hasCurrentAgreement(): bool
    {
        return (bool) $this->agreement?->isCurrent();
    }

    public function products(): HasMany
    {
        return $this->hasMany(Product::class);
    }

    public function orderItems(): HasMany
    {
        return $this->hasMany(OrderItem::class);
    }

    public function payouts(): HasMany
    {
        return $this->hasMany(Payout::class);
    }

    public function isVerified(): bool
    {
        return $this->status === ShopStatus::Verified;
    }
}
