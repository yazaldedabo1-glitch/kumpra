<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Api\V1\Seller\ProductController as SellerProductController;
use App\Http\Resources\ProductResource;
use App\Models\Product;
use App\Models\Shop;
use Illuminate\Http\Request;

/**
 * Dashboard admin : l'équipe Kumpra crée et modifie les produits d'une boutique vérifiée,
 * pour les vendeurs peu à l'aise avec l'outil. Mêmes règles que l'espace vendeur,
 * sans passage en modération : un produit enregistré par l'admin est publié.
 */
class ShopProductController extends SellerProductController
{
    protected function byAdmin(): bool
    {
        return true;
    }

    /** Fiche produit, avec sa boutique (lien de retour dans le dashboard). */
    public function show(Request $request, Product $product): ProductResource
    {
        return new ProductResource($product->load(['variants', 'images', 'category', 'shop']));
    }

    /** Boutique de l'URL (/admin/shops/{shop}/products). */
    protected function shop(Request $request): Shop
    {
        // index et store ne déclarent pas la boutique : la liaison implicite ne s'applique pas
        $shop = $request->route('shop');
        $shop = $shop instanceof Shop ? $shop : Shop::findOrFail((int) $shop);

        abort_unless($shop->isVerified(), 403, __('catalog.admin_shop_not_verified'));

        return $shop;
    }

    /** L'admin peut modifier le produit de n'importe quelle boutique. */
    protected function authorizeProduct(Request $request, Product $product): void {}
}
