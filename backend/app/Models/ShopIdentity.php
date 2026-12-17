<?php

namespace App\Models;

use App\Enums\IdentityDocumentType;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/** Dossier d'identité d'un vendeur (pièce + selfie vidéo), consulté par l'admin avant validation. */
class ShopIdentity extends Model
{
    public const FILES = ['front', 'back', 'selfie'];

    protected $fillable = [
        'shop_id',
        'document_type',
        'document_number',
        'front_path',
        'back_path',
        'selfie_path',
        'selfie_mime',
        'submitted_at',
    ];

    protected function casts(): array
    {
        return [
            'document_type' => IdentityDocumentType::class,
            'submitted_at' => 'datetime',
        ];
    }

    public function shop(): BelongsTo
    {
        return $this->belongsTo(Shop::class);
    }

    public function isComplete(): bool
    {
        return $this->document_type !== null
            && $this->front_path !== null
            && (! $this->document_type->needsBack() || $this->back_path !== null)
            && $this->selfie_path !== null;
    }

    /** Pièces encore attendues, pour guider le vendeur. */
    public function missing(): array
    {
        return array_values(array_filter([
            $this->document_type === null ? 'document_type' : null,
            $this->front_path === null ? 'front' : null,
            ($this->document_type?->needsBack() ?? true) && $this->back_path === null ? 'back' : null,
            $this->selfie_path === null ? 'selfie' : null,
        ]));
    }
}
