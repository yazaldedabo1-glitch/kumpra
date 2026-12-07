<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Api\V1\Seller\ProductImageController as SellerProductImageController;
use App\Models\Product;
use Illuminate\Http\Request;

/** Dashboard admin : photos d'un produit, pour le compte de sa boutique. */
class ProductImageController extends SellerProductImageController
{
    protected function authorizeProduct(Request $request, Product $product): void {}
}
