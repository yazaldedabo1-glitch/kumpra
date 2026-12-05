<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\CartResource;
use App\Models\CartItem;
use App\Models\ProductVariant;
use App\Services\CartService;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

/** Panier du client connecté (un seul panier, multi-vendeurs). */
class CartController extends Controller
{
    public function __construct(private CartService $carts) {}

    public function show(Request $request): CartResource
    {
        return $this->respond($request);
    }

    /** Ajoute une variante ; si elle est déjà dans le panier, la quantité s'additionne. */
    public function add(Request $request): CartResource
    {
        $data = $request->validate([
            'variant_id' => ['required', 'integer'],
            'quantity' => ['sometimes', 'integer', 'min:1', 'max:'.config('kumpra.orders.max_quantity_per_item')],
        ]);

        $variant = ProductVariant::with('product.shop')->find($data['variant_id']);
        if (! $variant || ! $this->carts->isPurchasable($variant)) {
            throw ValidationException::withMessages(['variant_id' => __('orders.unavailable')]);
        }

        $cart = $this->carts->cartFor($request->user());
        $item = $cart->items()->firstOrNew(['product_variant_id' => $variant->id]);
        $quantity = min(($item->quantity ?? 0) + ($data['quantity'] ?? 1), config('kumpra.orders.max_quantity_per_item'));
        $this->ensureStock($variant, $quantity);

        $item->quantity = $quantity;
        $item->save();
        $cart->touch();

        return $this->respond($request);
    }

    public function update(Request $request, CartItem $item): CartResource
    {
        $this->authorizeItem($request, $item);
        $data = $request->validate([
            'quantity' => ['required', 'integer', 'min:1', 'max:'.config('kumpra.orders.max_quantity_per_item')],
        ]);

        $this->ensureStock($item->variant, $data['quantity']);
        $item->update($data);

        return $this->respond($request);
    }

    public function remove(Request $request, CartItem $item): CartResource
    {
        $this->authorizeItem($request, $item);
        $item->delete();

        return $this->respond($request);
    }

    public function clear(Request $request): CartResource
    {
        $this->carts->cartFor($request->user())->items()->delete();

        return $this->respond($request);
    }

    private function respond(Request $request): CartResource
    {
        return new CartResource($this->carts->load($this->carts->cartFor($request->user())));
    }

    private function ensureStock(?ProductVariant $variant, int $quantity): void
    {
        if (! $variant || $variant->stock < $quantity) {
            throw ValidationException::withMessages([
                'quantity' => __('orders.insufficient_stock', ['stock' => $variant?->stock ?? 0]),
            ]);
        }
    }

    private function authorizeItem(Request $request, CartItem $item): void
    {
        abort_unless($item->cart->user_id === $request->user()->id, 404);
    }
}
