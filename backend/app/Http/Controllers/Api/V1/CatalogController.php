<?php

namespace App\Http\Controllers\Api\V1;

use App\Enums\ReviewStatus;
use App\Enums\ShopStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\CategoryResource;
use App\Http\Resources\ProductResource;
use App\Http\Resources\ShopResource;
use App\Models\Category;
use App\Models\Product;
use App\Models\Review;
use App\Models\Shop;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Validation\Rule;

/** Catalogue public : utilisé par l'app client et la vitrine web, sans connexion. */
class CatalogController extends Controller
{
    /** Arborescence des catégories actives. */
    public function categories(): AnonymousResourceCollection
    {
        $all = Category::where('is_active', true)->orderBy('position')->orderBy('id')->get();
        $byParent = $all->groupBy('parent_id');

        $attach = function (Category $category) use (&$attach, $byParent) {
            return $category->setRelation('children', $byParent->get($category->id, collect())->each($attach)->values());
        };

        return CategoryResource::collection($byParent->get(null, collect())->each($attach)->values());
    }

    public function products(Request $request): AnonymousResourceCollection
    {
        $filters = $request->validate([
            'q' => ['nullable', 'string', 'max:100'],
            'category' => ['nullable', 'string'],
            'shop' => ['nullable', 'string'],
            'min_price' => ['nullable', 'integer', 'min:0'],
            'max_price' => ['nullable', 'integer', 'min:0'],
            'in_stock' => ['nullable', 'boolean'],
            'sort' => ['nullable', Rule::in(['newest', 'price_asc', 'price_desc', 'best_selling'])],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:50'],
        ]);

        $query = Product::visible()->withRating()->with(['variants', 'images', 'shop']);

        if (! empty($filters['q'])) {
            // Meilisearch en production (tolère les fautes de frappe) ; filtres et tri restent en SQL
            $ids = Product::search($filters['q'])->take(1000)->keys();
            $query->whereIn('products.id', $ids);
        }

        if (! empty($filters['category'])) {
            $category = Category::where('slug', $filters['category'])->orWhere('id', $filters['category'])->firstOrFail();
            $query->whereIn('category_id', $category->descendantIds());
        }

        if (! empty($filters['shop'])) {
            $query->whereHas('shop', fn ($q) => $q->where('slug', $filters['shop']));
        }

        $priceRange = fn ($q) => $q
            ->when(isset($filters['min_price']), fn ($q) => $q->where('price', '>=', $filters['min_price']))
            ->when(isset($filters['max_price']), fn ($q) => $q->where('price', '<=', $filters['max_price']))
            ->when(! empty($filters['in_stock']), fn ($q) => $q->where('stock', '>', 0));

        if (isset($filters['min_price']) || isset($filters['max_price']) || ! empty($filters['in_stock'])) {
            $query->whereHas('variants', $priceRange);
        }

        $minPrice = '(select min(price) from product_variants where product_variants.product_id = products.id and product_variants.deleted_at is null)';

        // articles vendus (commandes non annulées ni retournées), pour « Mais vendidos »
        $sold = "(select coalesce(sum(order_items.quantity), 0) from order_items join product_variants on product_variants.id = order_items.product_variant_id where product_variants.product_id = products.id and order_items.status not in ('cancelled', 'returned'))";

        match ($filters['sort'] ?? 'newest') {
            'best_selling' => $query->selectRaw("{$sold} as sold_count")->orderByDesc('sold_count')->latest('published_at')->latest('id'),
            'price_asc' => $query->orderByRaw("{$minPrice} asc"),
            'price_desc' => $query->orderByRaw("{$minPrice} desc"),
            default => $query->latest('published_at')->latest('id'),
        };

        return ProductResource::collection($query->paginate($filters['per_page'] ?? 20)->withQueryString());
    }

    public function product(string $slug): ProductResource
    {
        $product = Product::visible()->withRating()->where('slug', $slug)->firstOrFail();

        return new ProductResource($product->load(['variants', 'images', 'shop', 'category']));
    }

    public function shop(string $slug): ShopResource
    {
        $shop = Shop::where('slug', $slug)->where('status', ShopStatus::Verified)->firstOrFail();
        $stats = Review::where('status', ReviewStatus::Published)
            ->whereIn('product_id', $shop->products()->select('id'))
            ->selectRaw('count(*) as total, avg(rating) as average')
            ->first();
        $shop->setAttribute('rating', ['average' => $stats->total > 0 ? round((float) $stats->average, 1) : null, 'count' => (int) $stats->total]);

        return new ShopResource($shop);
    }
}
