<?php

use App\Http\Controllers\Api\V1\Admin\CategoryController as AdminCategoryController;
use App\Http\Controllers\Api\V1\Admin\ProductController as AdminProductController;
use App\Http\Controllers\Api\V1\Admin\ShopController as AdminShopController;
use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\CatalogController;
use App\Http\Controllers\Api\V1\Seller\ProductController as SellerProductController;
use App\Http\Controllers\Api\V1\Seller\ProductImageController;
use App\Http\Controllers\Api\V1\SellerShopController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    Route::get('/health', fn () => response()->json([
        'status' => 'ok',
        'app' => config('app.name'),
    ]));

    // catalogue public
    Route::get('/categories', [CatalogController::class, 'categories']);
    Route::get('/products', [CatalogController::class, 'products']);
    Route::get('/products/{slug}', [CatalogController::class, 'product']);
    Route::get('/shops/{slug}', [CatalogController::class, 'shop']);

    Route::prefix('auth')->middleware('throttle:auth')->group(function () {
        Route::post('/otp/request', [AuthController::class, 'requestCode']);
        Route::post('/otp/verify', [AuthController::class, 'verifyCode']);
    });

    Route::middleware('auth:sanctum')->group(function () {
        Route::get('/me', [AuthController::class, 'me']);
        Route::post('/auth/logout', [AuthController::class, 'logout']);

        // espace vendeur : tout utilisateur connecté peut demander l'ouverture d'une boutique
        Route::prefix('seller')->group(function () {
            Route::get('/shop', [SellerShopController::class, 'show']);
            Route::post('/shop', [SellerShopController::class, 'store']);
            Route::patch('/shop', [SellerShopController::class, 'update']);
            Route::apiResource('products', SellerProductController::class);
            Route::post('/products/{product}/images', [ProductImageController::class, 'store']);
            Route::put('/products/{product}/images/order', [ProductImageController::class, 'reorder']);
            Route::delete('/products/{product}/images/{image}', [ProductImageController::class, 'destroy']);
        });

        Route::prefix('admin')->middleware('role:admin')->group(function () {
            Route::get('/shops', [AdminShopController::class, 'index']);
            Route::get('/shops/{shop}', [AdminShopController::class, 'show']);
            Route::post('/shops/{shop}/approve', [AdminShopController::class, 'approve']);
            Route::post('/shops/{shop}/reject', [AdminShopController::class, 'reject']);
            Route::post('/shops/{shop}/suspend', [AdminShopController::class, 'suspend']);

            Route::get('/products', [AdminProductController::class, 'index']);
            Route::post('/products/{product}/approve', [AdminProductController::class, 'approve']);
            Route::post('/products/{product}/reject', [AdminProductController::class, 'reject']);

            Route::apiResource('categories', AdminCategoryController::class)->except('show');
        });
    });
});
