<?php

namespace App\Http\Controllers\Api\V1\Seller;

use App\Http\Controllers\Controller;
use App\Http\Resources\ProductResource;
use App\Models\Product;
use App\Models\ProductImage;
use App\Services\ProductImageService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/** Photos d'un produit du vendeur : ajout, suppression, ordre d'affichage. */
class ProductImageController extends Controller
{
    public function __construct(private ProductImageService $images) {}

    public function store(Request $request, Product $product): JsonResponse
    {
        $this->authorizeProduct($request, $product);

        $data = $request->validate([
            'image' => ['required', 'image', 'mimes:jpeg,png,webp', 'max:'.config('kumpra.images.max_upload_kb')],
            'variant_id' => ['nullable', 'integer', Rule::exists('product_variants', 'id')->where('product_id', $product->id)],
        ]);

        abort_if(
            $product->images()->count() >= config('kumpra.images.max_per_product'),
            422,
            __('catalog.too_many_images', ['max' => config('kumpra.images.max_per_product')]),
        );

        $this->images->store($product, $data['image'], $data['variant_id'] ?? null);

        return (new ProductResource($product->fresh(['images', 'variants', 'category'])))->response()->setStatusCode(201);
    }

    public function destroy(Request $request, Product $product, ProductImage $image): ProductResource
    {
        $this->authorizeProduct($request, $product);
        abort_unless($image->product_id === $product->id, 404);

        $this->images->delete($image);

        return new ProductResource($product->fresh(['images', 'variants', 'category']));
    }

    /** Nouvel ordre : la première photo devient la photo principale. */
    public function reorder(Request $request, Product $product): ProductResource
    {
        $this->authorizeProduct($request, $product);

        $data = $request->validate([
            'order' => ['required', 'array'],
            'order.*' => ['integer', Rule::exists('product_images', 'id')->where('product_id', $product->id)],
        ]);

        foreach (array_values($data['order']) as $position => $id) {
            $product->images()->whereKey($id)->update(['position' => $position]);
        }

        return new ProductResource($product->fresh(['images', 'variants', 'category']));
    }

    protected function authorizeProduct(Request $request, Product $product): void
    {
        $shop = $request->user()->shops()->first();

        abort_unless($shop?->isVerified(), 403, __('catalog.shop_not_verified'));
        abort_unless($product->shop_id === $shop->id, 404);
    }
}
