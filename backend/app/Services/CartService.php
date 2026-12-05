<?php

namespace App\Services;

use App\Enums\ProductStatus;
use App\Enums\ShopStatus;
use App\Models\Cart;
use App\Models\CartItem;
use App\Models\ProductVariant;
use App\Models\User;

class CartService
{
    public function cartFor(User $user): Cart
    {
        return $user->cart()->firstOrCreate();
    }

    /** Panier avec ses articles, produits, boutiques et photos chargés. */
    public function load(Cart $cart): Cart
    {
        return $cart->load([
            'items' => fn ($q) => $q->oldest('id'),
            'items.variant' => fn ($q) => $q->withTrashed(),
            'items.variant.product' => fn ($q) => $q->withTrashed(),
            'items.variant.product.shop',
            'items.variant.product.images',
        ]);
    }

    /** Raison pour laquelle l'article ne peut pas être commandé, ou null s'il est disponible. */
    public function problem(CartItem $item): ?string
    {
        $variant = $item->variant;
        $product = $variant?->product;

        return match (true) {
            ! $variant || $variant->trashed() || ! $product || $product->trashed()
                || $product->status !== ProductStatus::Active
                || $product->shop?->status !== ShopStatus::Verified => 'unavailable',
            $variant->stock === 0 => 'out_of_stock',
            $variant->stock < $item->quantity => 'insufficient_stock',
            default => null,
        };
    }

    public function isPurchasable(ProductVariant $variant): bool
    {
        $product = $variant->product;

        return $product && ! $product->trashed()
            && $product->status === ProductStatus::Active
            && $product->shop?->status === ShopStatus::Verified;
    }
}
