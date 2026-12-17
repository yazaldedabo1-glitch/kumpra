<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/** Contrat vendeur accepté électroniquement (case cochée, nom saisi, validation). */
class SellerAgreement extends Model
{
    protected $fillable = [
        'shop_id',
        'user_id',
        'version',
        'locale',
        'signer_name',
        'phone',
        'body',
        'body_sha256',
        'ip',
        'user_agent',
        'channel',
        'accepted_at',
    ];

    protected function casts(): array
    {
        return ['accepted_at' => 'datetime'];
    }

    public function shop(): BelongsTo
    {
        return $this->belongsTo(Shop::class);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function isCurrent(): bool
    {
        return $this->version === config('kumpra.seller_contract.version');
    }
}
