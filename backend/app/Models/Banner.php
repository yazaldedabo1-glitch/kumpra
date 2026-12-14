<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/** Bannière publicitaire de l'accueil de l'app client. */
class Banner extends Model
{
    public const LINK_TYPES = ['none', 'category', 'product', 'search'];

    protected $fillable = [
        'product_id', 'discount_percent', 'title', 'subtitle', 'cta', 'color', 'image_path', 'link_type', 'link_value', 'position', 'is_active', 'starts_at', 'ends_at',
    ];

    protected function casts(): array
    {
        return [
            'is_active' => 'boolean',
            'position' => 'integer',
            'starts_at' => 'datetime',
            'ends_at' => 'datetime',
        ];
    }

    /** Promotion d'un vendeur (bannière automatique), sinon null. */
    public function product(): BelongsTo
    {
        return $this->belongsTo(Product::class);
    }

    /** Actives et dans leur période d'affichage ; une promotion vendeur seulement si le produit est en vente. */
    public function scopeLive(Builder $query): void
    {
        $query->where('is_active', true)
            ->where(fn ($q) => $q->whereNull('product_id')->orWhereHas('product', fn ($p) => $p->visible()))
            ->where(fn ($q) => $q->whereNull('starts_at')->orWhere('starts_at', '<=', now()))
            ->where(fn ($q) => $q->whereNull('ends_at')->orWhere('ends_at', '>=', now()));
    }
}
