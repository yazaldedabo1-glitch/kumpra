<?php

namespace App\Http\Resources;

use App\Services\CartService;
use App\Services\ProductImageService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** Panier regroupé par boutique, avec les problèmes éventuels (stock, produit retiré). @mixin \App\Models\Cart */
class CartResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $carts = app(CartService::class);
        $images = app(ProductImageService::class);

        $items = $this->items->map(function ($item) use ($carts, $images) {
            $variant = $item->variant;
            $product = $variant?->product;
            $image = $product?->images->sortBy('position')->first();
            $problem = $carts->problem($item);

            return [
                'id' => $item->id,
                'variant_id' => $item->product_variant_id,
                'product' => $product ? ['id' => $product->id, 'slug' => $product->slug, 'name' => $product->name] : null,
                'attributes' => $variant?->attributes,
                'thumb_url' => $image ? $images->url(ProductImageService::thumbPath($image->path)) : null,
                'unit_price' => $variant?->price,
                'quantity' => $item->quantity,
                'line_total' => $problem === 'unavailable' ? 0 : $variant->price * $item->quantity,
                'stock' => $variant?->stock,
                'problem' => $problem,
                'shop' => $product?->shop ? ['id' => $product->shop->id, 'name' => $product->shop->name] : null,
            ];
        });

        $orderable = $items->whereNull('problem');

        return [
            'shops' => $items->groupBy(fn ($item) => $item['shop']['id'] ?? 0)->map(fn ($shopItems) => [
                'shop' => $shopItems->first()['shop'],
                'items' => $shopItems->values(),
                'subtotal' => $shopItems->whereNull('problem')->sum('line_total'),
            ])->values(),
            'items_count' => $items->sum('quantity'),
            'subtotal' => $orderable->sum('line_total'),
            'delivery_fee' => $orderable->isEmpty() ? 0 : $this->deliveryFee($orderable->pluck('shop.id')->unique()->count()),
            'has_problems' => $items->whereNotNull('problem')->isNotEmpty(),
            'currency' => 'XOF',
        ];
    }

    private function deliveryFee(int $shops): int
    {
        return config('kumpra.delivery.base_fee') + max(0, $shops - 1) * config('kumpra.delivery.extra_shop_fee');
    }
}
