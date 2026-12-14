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
    /**
     * Catalogue complet pour l'admin : filtres boutique, statut et recherche par nom.
     * Sans statut, tout sauf les produits archivés ; la file de modération sort la plus ancienne d'abord.
     */
    public function index(Request $request): AnonymousResourceCollection
    {
        $request->validate([
            'status' => ['nullable', Rule::enum(ProductStatus::class)],
            'shop_id' => ['nullable', 'integer'],
            'q' => ['nullable', 'string', 'max:100'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:50'],
        ]);
        $pending = $request->status === ProductStatus::PendingReview->value;

        $products = Product::with(['variants', 'images', 'shop', 'category'])
            ->when($request->status, fn ($q, $status) => $q->where('status', $status), fn ($q) => $q->where('status', '!=', ProductStatus::Archived))
            ->when($request->shop_id, fn ($q, $shop) => $q->where('shop_id', $shop))
            ->when($request->q, fn ($q, $text) => $q->where('name', 'like', '%'.addcslashes($text, '%_\\').'%'))
            ->orderBy('updated_at', $pending ? 'asc' : 'desc')
            ->orderBy('id')
            ->paginate($request->integer('per_page', 20));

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
