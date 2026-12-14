<?php

namespace App\Http\Controllers\Api\V1\Seller;

use App\Enums\ProductStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\ProductResource;
use App\Models\Product;
use App\Models\Shop;
use App\Services\FavoriteAlerts;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

/** Espace vendeur : gestion des produits de sa boutique (boutique vérifiée uniquement). */
class ProductController extends Controller
{
    /** Champs dont la modification renvoie le produit en modération. */
    private const REVIEWED_FIELDS = ['name', 'description', 'category_id'];

    public function index(Request $request): AnonymousResourceCollection
    {
        $request->validate(['status' => ['nullable', Rule::enum(ProductStatus::class)]]);

        $products = $this->shop($request)->products()
            ->with(['variants', 'images', 'category'])
            ->when($request->status, fn ($q, $status) => $q->where('status', $status))
            ->latest('id')
            ->paginate(20);

        return ProductResource::collection($products);
    }

    public function show(Request $request, Product $product): ProductResource
    {
        $this->authorizeProduct($request, $product);

        return new ProductResource($product->load(['variants', 'images', 'category']));
    }

    /** Nouveau produit : envoyé en modération, sauf s'il est enregistré comme brouillon. */
    public function store(Request $request): JsonResponse
    {
        $shop = $this->shop($request);
        $data = $this->validated($request, creating: true);

        $product = DB::transaction(function () use ($shop, $data) {
            $product = $shop->products()->create([
                'category_id' => $data['category_id'],
                'name' => $data['name'],
                'description' => $data['description'] ?? null,
                'slug' => $this->uniqueSlug($data['name']),
                'status' => ($data['draft'] ?? false) ? ProductStatus::Draft : $this->submittedStatus(),
                'published_at' => ($data['draft'] ?? false) || ! $this->byAdmin() ? null : now(),
            ]);
            $this->syncVariants($product, $data['variants']);

            return $product;
        });

        return (new ProductResource($product->load(['variants', 'images', 'category'])))
            ->additional(['message' => __($this->byAdmin() ? 'catalog.product_published' : 'catalog.product_submitted')])
            ->response()
            ->setStatusCode(201);
    }

    /**
     * Modification. Prix et stock changent sans nouvelle validation ; nom, description ou catégorie
     * renvoient un produit actif ou refusé en modération.
     */
    public function update(Request $request, Product $product): ProductResource
    {
        $this->authorizeProduct($request, $product);
        $data = $this->validated($request, creating: false);

        DB::transaction(function () use ($product, $data) {
            $product->fill(collect($data)->only(self::REVIEWED_FIELDS)->all());

            $needsReview = ! $this->byAdmin()
                && $product->isDirty(self::REVIEWED_FIELDS)
                && in_array($product->status, [ProductStatus::Active, ProductStatus::Rejected], true);

            // le formulaire web envoie toujours « draft » : « false » ne republie qu'un brouillon, un produit refusé
            // ou en attente ; un produit en ligne dont seuls le prix ou le stock changent reste en ligne
            $draft = $data['draft'] ?? null;
            $waiting = [ProductStatus::Draft, ProductStatus::Rejected, ProductStatus::PendingReview];
            if ($draft === true) {
                $product->status = ProductStatus::Draft;
            } elseif ($needsReview || ($product->status === ProductStatus::Rejected && ! $this->byAdmin())) {
                $product->status = ProductStatus::PendingReview;
            } elseif ($draft === false && in_array($product->status, $waiting, true)) {
                $product->status = $this->submittedStatus();
            }

            if ($product->status !== ProductStatus::Rejected) {
                $product->rejection_reason = null;
            }

            if ($product->status === ProductStatus::Active) {
                $product->published_at ??= now();
            }

            $product->save();

            if (isset($data['variants'])) {
                $this->syncVariants($product, $data['variants']);
            }
        });

        if (isset($data['variants'])) {
            app(FavoriteAlerts::class)->priceChanged($product); // baisse de prix : clients qui l'ont en favori
        }

        return new ProductResource($product->fresh(['variants', 'images', 'category']));
    }

    /** Retire le produit de la vente (archivé, conservé pour l'historique des commandes). */
    public function destroy(Request $request, Product $product): Response
    {
        $this->authorizeProduct($request, $product);
        $product->update(['status' => ProductStatus::Archived]);
        $product->delete();

        return response()->noContent();
    }

    /** Vrai quand l'admin agit pour le compte d'une boutique : pas de passage en modération. */
    protected function byAdmin(): bool
    {
        return false;
    }

    /** Statut d'un produit soumis (non brouillon). */
    private function submittedStatus(): ProductStatus
    {
        return $this->byAdmin() ? ProductStatus::Active : ProductStatus::PendingReview;
    }

    protected function shop(Request $request): Shop
    {
        $shop = $request->user()->shops()->first();

        abort_if($shop === null, 403, __('catalog.no_shop')); // ex. compte admin qui ouvre l'espace vendeur
        abort_unless($shop->isVerified(), 403, __('catalog.shop_not_verified'));

        return $shop;
    }

    protected function authorizeProduct(Request $request, Product $product): void
    {
        abort_unless($product->shop_id === $this->shop($request)->id, 404);
    }

    private function validated(Request $request, bool $creating): array
    {
        $required = $creating ? 'required' : 'sometimes';

        return $request->validate([
            'name' => [$required, 'string', 'min:2', 'max:150'],
            'description' => ['nullable', 'string', 'max:5000'],
            'category_id' => [$required, 'integer', Rule::exists('categories', 'id')->where('is_active', true)],
            'draft' => ['sometimes', 'boolean'],
            'variants' => [$required, 'array', 'min:1', 'max:50'],
            'variants.*.id' => ['sometimes', 'integer'],
            'variants.*.sku' => ['nullable', 'string', 'max:64'],
            'variants.*.attributes' => ['nullable', 'array', 'max:5'],
            'variants.*.attributes.*' => ['string', 'max:50'],
            'variants.*.price' => ['required', 'integer', 'min:1', 'max:100000000'],
            'variants.*.compare_at_price' => ['nullable', 'integer', 'gt:variants.*.price'],
            'variants.*.stock' => ['required', 'integer', 'min:0', 'max:100000'],
        ]);
    }

    /** Met à jour les variantes envoyées (avec id), crée les nouvelles, supprime les absentes. */
    private function syncVariants(Product $product, array $variants): void
    {
        $existing = $product->variants()->get()->keyBy('id');
        $kept = [];

        foreach (array_values($variants) as $index => $input) {
            $attributes = [
                'sku' => $input['sku'] ?? null,
                'attributes' => $input['attributes'] ?? null,
                'price' => $input['price'],
                'compare_at_price' => $input['compare_at_price'] ?? null,
                'stock' => $input['stock'],
                'is_default' => $index === 0,
            ];

            if (isset($input['id']) && $existing->has($input['id'])) {
                $existing[$input['id']]->update($attributes);
                $kept[] = $input['id'];
            } else {
                $kept[] = $product->variants()->create($attributes)->id;
            }
        }

        $product->variants()->whereNotIn('id', $kept)->delete();
    }

    private function uniqueSlug(string $name): string
    {
        $base = Str::slug($name) ?: 'produto';
        $slug = $base;

        while (Product::withTrashed()->where('slug', $slug)->exists()) {
            $slug = $base.'-'.Str::lower(Str::random(5));
        }

        return $slug;
    }
}
