<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\ProductStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\ProductResource;
use App\Models\Product;
use App\Services\FavoriteAlerts;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

/** Dashboard admin : modération des produits. */
class ProductController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $request->validate(['status' => ['nullable', Rule::enum(ProductStatus::class)]]);

        $products = Product::with(['variants', 'images', 'shop', 'category'])
            ->when($request->status, fn ($q, $status) => $q->where('status', $status))
            ->oldest('updated_at')
            ->paginate(20);

        return ProductResource::collection($products);
    }

    public function approve(Product $product): ProductResource
    {
        $this->ensurePending($product);
        $product->update([
            'status' => ProductStatus::Active,
            'rejection_reason' => null,
            'published_at' => $product->published_at ?? now(),
        ]);
        app(FavoriteAlerts::class)->priceChanged($product); // prix baissé pendant la modération : alerte à la mise en ligne

        return new ProductResource($product->load(['variants', 'shop', 'category']));
    }

    public function reject(Request $request, Product $product): ProductResource
    {
        $data = $request->validate(['reason' => ['required', 'string', 'max:255']]);
        $this->ensurePending($product);
        $product->update(['status' => ProductStatus::Rejected, 'rejection_reason' => $data['reason']]);

        return new ProductResource($product->load(['variants', 'shop', 'category']));
    }

    private function ensurePending(Product $product): void
    {
        if ($product->status !== ProductStatus::PendingReview) {
            throw ValidationException::withMessages([
                'status' => __('catalog.invalid_transition', ['status' => $product->status->value]),
            ]);
        }
    }
}
