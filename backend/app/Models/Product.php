<?php

namespace App\Models;

use App\Enums\ProductStatus;
use App\Enums\ReviewStatus;
use App\Enums\ShopStatus;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;
use Laravel\Scout\Searchable;

class Product extends Model
{
    use HasFactory, Searchable, SoftDeletes;

    protected $fillable = [
        'shop_id',
        'category_id',
        'name',
        'slug',
        'description',
        'status',
        'rejection_reason',
        'published_at',
    ];

    protected function casts(): array
    {
        return [
            'status' => ProductStatus::class,
            'published_at' => 'datetime',
        ];
    }

    public function shop(): BelongsTo
    {
        return $this->belongsTo(Shop::class);
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    /** Clients qui ont ce produit en favori (le vendeur n'en voit que le nombre). */
    public function favoritedBy(): BelongsToMany
    {
        return $this->belongsToMany(User::class, 'favorites')->withTimestamps();
    }

    public function variants(): HasMany
    {
        return $this->hasMany(ProductVariant::class);
    }

    public function images(): HasMany
    {
        return $this->hasMany(ProductImage::class)->orderBy('position');
    }

    public function reviews(): HasMany
    {
        return $this->hasMany(Review::class);
    }

    /** Produits visibles par les clients : actifs, d'une boutique vérifiée, avec au moins une variante. */
    /** Note moyenne et nombre d'avis publiés (attributs rating_avg, rating_count). */
    public function scopeWithRating(Builder $query): void
    {
        $published = fn (Builder $q) => $q->where('status', ReviewStatus::Published);
        $query->withCount(['reviews as rating_count' => $published])->withAvg(['reviews as rating_avg' => $published], 'rating');
    }

    public function scopeVisible(Builder $query): void
    {
        $query->where('status', ProductStatus::Active)
            ->whereHas('shop', fn (Builder $q) => $q->where('status', ShopStatus::Verified))
            ->whereHas('variants');
    }

    /** Seuls les produits visibles par les clients sont indexés. */
    public function shouldBeSearchable(): bool
    {
        return ! $this->trashed()
            && $this->status === ProductStatus::Active
            && $this->shop?->status === ShopStatus::Verified
            && $this->variants()->exists();
    }

    /** Document envoyé à Meilisearch. */
    public function toSearchableArray(): array
    {
        $this->loadMissing(['shop', 'category', 'variants']);
        $categoryIds = [];
        $categoryNames = [];

        for ($category = $this->category; $category; $category = $category->parent) {
            $categoryIds[] = $category->id;
            $categoryNames = [...$categoryNames, ...array_values($category->name ?? [])];
        }

        return [
            'id' => $this->id,
            'name' => $this->name,
            'description' => (string) $this->description,
            'shop_id' => $this->shop_id,
            'shop_name' => $this->shop?->name,
            'category_ids' => $categoryIds,
            'category_names' => array_values(array_unique($categoryNames)),
            'price_min' => (int) $this->variants->min('price'),
            'in_stock' => $this->variants->sum('stock') > 0,
            'published_at' => $this->published_at?->timestamp,
        ];
    }

    /** Ajoute ou retire le produit de l'index selon son état actuel. */
    public function syncSearchIndex(): void
    {
        $this->shouldBeSearchable() ? $this->searchable() : $this->unsearchable();
    }
}
