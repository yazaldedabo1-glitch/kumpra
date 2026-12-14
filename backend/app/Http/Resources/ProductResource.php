<?php

namespace App\Http\Resources;

use App\Models\Product;
use App\Services\ProductImageService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin Product */
class ProductResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $public = ! $request->is('api/v1/seller/*', 'api/v1/admin/*');
        $images = app(ProductImageService::class);

        return [
            'id' => $this->id,
            // espace vendeur : nombre de clients qui l'ont en favori (jamais qui)
            'favorites_count' => $this->when(! $public && isset($this->favorites_count), fn () => (int) $this->favorites_count),
            'sold_count' => $this->when(isset($this->sold_count), fn () => (int) $this->sold_count),
            'slug' => $this->slug,
            'name' => $this->name,
            'description' => $this->description,
            'status' => $this->when(! $public, $this->status),
            'status_reason' => $this->when(! $public, $this->rejection_reason),
            'price_from' => $this->whenLoaded('variants', fn () => $this->variants->min('price')),
            'in_stock' => $this->whenLoaded('variants', fn () => $this->variants->sum('stock') > 0),
            'currency' => 'XOF',
            'category_id' => $this->category_id,
            'category' => new CategoryResource($this->whenLoaded('category')),
            'shop' => $this->whenLoaded('shop', fn () => [
                'id' => $this->shop->id,
                'slug' => $this->shop->slug,
                'name' => $this->shop->name,
                'neighborhood' => $this->shop->neighborhood,
            ]),
            'images' => $this->whenLoaded('images', fn () => $this->images->map(fn ($image) => [
                'id' => $image->id,
                'url' => $images->url($image->path),
                'thumb_url' => $images->url(ProductImageService::thumbPath($image->path)),
                'width' => $image->width,
                'height' => $image->height,
                'variant_id' => $image->product_variant_id,
            ])),
            'rating' => $this->when(array_key_exists('rating_count', $this->getAttributes()), fn () => [
                'average' => $this->rating_count > 0 ? round((float) $this->rating_avg, 1) : null,
                'count' => (int) $this->rating_count,
            ]),
            'variants' => ProductVariantResource::collection($this->whenLoaded('variants')),
            'published_at' => $this->published_at,
        ];
    }
}
