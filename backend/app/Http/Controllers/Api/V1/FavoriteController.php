<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\ProductResource;
use App\Models\Product;
use App\Services\FavoriteAlerts;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;
use Illuminate\Validation\Rule;

/** Favoris du client (« pour plus tard ») : produits encore en vente, avec stock à jour. */
class FavoriteController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $products = Product::visible()->withRating()->with(['variants', 'images', 'shop'])
            ->join('favorites', 'favorites.product_id', '=', 'products.id')
            ->where('favorites.user_id', $request->user()->id)
            ->orderByDesc('favorites.created_at')->orderByDesc('favorites.id')
            ->select('products.*')
            ->limit(200)->get();

        return ProductResource::collection($products);
    }

    /** Ajout idempotent (un appui répété ou un envoi rejoué ne crée pas de doublon). */
    public function store(Request $request, FavoriteAlerts $alerts): Response
    {
        $data = $request->validate([
            'product_id' => ['required', 'integer', Rule::exists('products', 'id')],
        ]);
        abort_unless(Product::visible()->whereKey($data['product_id'])->exists(), 404);

        $attached = $request->user()->favoriteProducts()->syncWithoutDetaching([$data['product_id']])['attached'];
        if ($attached !== []) {
            $alerts->remember($request->user(), Product::find($data['product_id'])); // prix de référence des alertes
        }

        return response()->noContent();
    }

    public function destroy(Request $request, int $product): Response
    {
        $request->user()->favoriteProducts()->detach($product);

        return response()->noContent();
    }
}
