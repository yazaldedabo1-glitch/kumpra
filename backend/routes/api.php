<?php

use App\Http\Controllers\Api\V1\Admin\ShopController as AdminShopController;
use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\SellerShopController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    Route::get('/health', fn () => response()->json([
        'status' => 'ok',
        'app' => config('app.name'),
    ]));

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
        });

        Route::prefix('admin')->middleware('role:admin')->group(function () {
            Route::get('/shops', [AdminShopController::class, 'index']);
            Route::get('/shops/{shop}', [AdminShopController::class, 'show']);
            Route::post('/shops/{shop}/approve', [AdminShopController::class, 'approve']);
            Route::post('/shops/{shop}/reject', [AdminShopController::class, 'reject']);
            Route::post('/shops/{shop}/suspend', [AdminShopController::class, 'suspend']);
        });
    });
});
