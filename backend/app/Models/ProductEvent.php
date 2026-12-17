<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/** Geste d'un client utilisé pour les suggestions : produit vu, recherche, ajout au panier. */
class ProductEvent extends Model
{
    public const TYPES = ['view', 'search', 'cart'];

    public const UPDATED_AT = null;

    protected $fillable = ['user_id', 'visitor_id', 'type', 'product_id', 'query', 'created_at'];

    public function product(): BelongsTo
    {
        return $this->belongsTo(Product::class);
    }
}
