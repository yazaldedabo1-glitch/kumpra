<?php

use App\Http\Controllers\Api\V1\AddressController;
use App\Http\Controllers\Api\V1\Admin\BannerController as AdminBannerController;
use App\Http\Controllers\Api\V1\Admin\CashController as AdminCashController;
use App\Http\Controllers\Api\V1\Admin\CategoryController as AdminCategoryController;
use App\Http\Controllers\Api\V1\Admin\CourierController as AdminCourierController;
use App\Http\Controllers\Api\V1\Admin\DashboardController as AdminDashboardController;
use App\Http\Controllers\Api\V1\Admin\DeliveryZoneController as AdminDeliveryZoneController;
use App\Http\Controllers\Api\V1\Admin\OrderController as AdminOrderController;
use App\Http\Controllers\Api\V1\Admin\PayoutController as AdminPayoutController;
use App\Http\Controllers\Api\V1\Admin\ProductController as AdminProductController;
use App\Http\Controllers\Api\V1\Admin\ProductImageController as AdminProductImageController;
use App\Http\Controllers\Api\V1\Admin\ReportController as AdminReportController;
use App\Http\Controllers\Api\V1\Admin\ReviewController as AdminReviewController;
use App\Http\Controllers\Api\V1\Admin\SellerAccountController as AdminSellerAccountController;
use App\Http\Controllers\Api\V1\Admin\ShopController as AdminShopController;
use App\Http\Controllers\Api\V1\Admin\ShopProductController as AdminShopProductController;
use App\Http\Controllers\Api\V1\Admin\TeamController as AdminTeamController;
use App\Http\Controllers\Api\V1\Admin\UserPasswordController as AdminUserPasswordController;
use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\BannerController;
use App\Http\Controllers\Api\V1\CartController;
use App\Http\Controllers\Api\V1\CatalogController;
use App\Http\Controllers\Api\V1\Courier\DeliveryController as CourierDeliveryController;
use App\Http\Controllers\Api\V1\DeliveryZoneController;
use App\Http\Controllers\Api\V1\DeviceController;
use App\Http\Controllers\Api\V1\FavoriteController;
use App\Http\Controllers\Api\V1\OrangeMoneyController;
use App\Http\Controllers\Api\V1\OrderController;
use App\Http\Controllers\Api\V1\RecommendationController;
use App\Http\Controllers\Api\V1\ReviewController;
use App\Http\Controllers\Api\V1\Seller\ContractController as SellerContractController;
use App\Http\Controllers\Api\V1\Seller\IdentityController as SellerIdentityController;
use App\Http\Controllers\Api\V1\Seller\OrderController as SellerOrderController;
use App\Http\Controllers\Api\V1\Seller\PayoutController as SellerPayoutController;
use App\Http\Controllers\Api\V1\Seller\ProductController as SellerProductController;
use App\Http\Controllers\Api\V1\Seller\ProductImageController;
use App\Http\Controllers\Api\V1\Seller\RestockController as SellerRestockController;
use App\Http\Controllers\Api\V1\SellerShopController;
use App\Support\Heartbeat;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    // santé : base joignable (sinon 503) et planificateur qui tourne (surveillé chaque 15 min, voir docs/exploitation.md)
    Route::get('/health', function () {
        try {
            DB::select('select 1');
            $database = true;
        } catch (Throwable) {
            $database = false;
        }
        $age = Heartbeat::age();
        $scheduler = $age === null ? 'never' : ($age > config('kumpra.scheduler_late_after') ? 'late' : 'ok');

        return response()->json([
            'status' => $database ? 'ok' : 'down',
            'app' => config('app.name'),
            'database' => $database ? 'ok' : 'down',
            'scheduler' => $scheduler,
            'scheduler_age' => $age,
        ], $database ? 200 : 503);
    });

    // catalogue public
    Route::get('/categories', [CatalogController::class, 'categories']);
    Route::get('/banners', [BannerController::class, 'index']);
    Route::get('/delivery-zones', [DeliveryZoneController::class, 'index']);
    Route::get('/products', [CatalogController::class, 'products']);
    Route::get('/products/{slug}', [CatalogController::class, 'product']);
    Route::get('/products/{slug}/reviews', [ReviewController::class, 'index']);
    Route::get('/shops/{slug}', [CatalogController::class, 'shop']);

    // suggestions de produits : connecté ou non (en-tête X-Visitor-Id), voir docs/suggestions.md
    Route::get('/products/{slug}/similar', [RecommendationController::class, 'similar']);
    Route::get('/recommendations', [RecommendationController::class, 'index'])->middleware('throttle:60,1');
    Route::post('/events', [RecommendationController::class, 'store'])->middleware('throttle:60,1');
    Route::delete('/events', [RecommendationController::class, 'destroy'])->middleware('throttle:10,1');

    // notification serveur à serveur d'Orange Money (le statut est revérifié chez Orange)
    Route::post('/payments/orange-money/notify', [OrangeMoneyController::class, 'notify'])
        ->middleware('throttle:60,1')
        ->name('payments.orange-money.notify');

    // contrat vendeur lisible avant l'inscription (commission par défaut)
    Route::get('/seller-contract', [SellerContractController::class, 'publicShow']);

    // copie PDF du contrat vendeur par lien temporaire signé (ouvert dans le navigateur du téléphone)
    Route::get('/contracts/{agreement}/copy', [SellerContractController::class, 'signedCopy'])
        ->middleware(['signed', 'throttle:30,1'])
        ->name('contracts.copy');

    Route::prefix('auth')->middleware('throttle:auth')->group(function () {
        Route::post('/otp/request', [AuthController::class, 'requestCode']);
        Route::post('/otp/verify', [AuthController::class, 'verifyCode']);
        Route::post('/login', [AuthController::class, 'login']);
        Route::post('/register', [AuthController::class, 'register']);
    });

    Route::middleware(['auth:sanctum', 'token.extend'])->group(function () {
        Route::get('/me', [AuthController::class, 'me']);
        Route::patch('/me', [AuthController::class, 'update']);
        Route::delete('/me', [AuthController::class, 'destroy']);
        Route::put('/me/password', [AuthController::class, 'updatePassword'])->middleware('throttle:10,1');
        Route::post('/auth/logout', [AuthController::class, 'logout']);

        Route::apiResource('addresses', AddressController::class)->except('show');

        Route::get('/cart', [CartController::class, 'show']);
        Route::post('/cart/items', [CartController::class, 'add']);
        Route::patch('/cart/items/{item}', [CartController::class, 'update']);
        Route::delete('/cart/items/{item}', [CartController::class, 'remove']);
        Route::delete('/cart', [CartController::class, 'clear']);

        Route::get('/orders', [OrderController::class, 'index']);
        Route::post('/orders', [OrderController::class, 'store']);
        Route::get('/orders/{order}', [OrderController::class, 'show']);
        Route::post('/orders/{order}/cancel', [OrderController::class, 'cancel']);
        Route::post('/reviews', [ReviewController::class, 'store'])->middleware('throttle:20,1');
        Route::post('/devices', [DeviceController::class, 'store'])->middleware('throttle:30,1');
        Route::delete('/devices', [DeviceController::class, 'destroy']);
        Route::get('/favorites', [FavoriteController::class, 'index']);
        Route::post('/favorites', [FavoriteController::class, 'store'])->middleware('throttle:60,1');
        Route::delete('/favorites/{product}', [FavoriteController::class, 'destroy'])->whereNumber('product');

        // espace vendeur : tout utilisateur connecté peut demander l'ouverture d'une boutique
        Route::prefix('seller')->group(function () {
            Route::get('/shop', [SellerShopController::class, 'show']);
            Route::post('/shop', [SellerShopController::class, 'store']);
            Route::patch('/shop', [SellerShopController::class, 'update']);
            Route::get('/shop/identity', [SellerIdentityController::class, 'show']);
            Route::post('/shop/identity', [SellerIdentityController::class, 'store'])->middleware('throttle:30,1');
            Route::get('/contract', [SellerContractController::class, 'show']);
            Route::post('/contract', [SellerContractController::class, 'accept'])->middleware('throttle:20,1');
            Route::get('/contract/copy', [SellerContractController::class, 'copy'])->middleware('throttle:30,1');
            Route::get('/contract/copy-link', [SellerContractController::class, 'copyLink'])->middleware('throttle:30,1');
            Route::get('/products/import/template', [SellerProductController::class, 'importTemplate']);
            Route::post('/products/import', [SellerProductController::class, 'import'])->middleware('throttle:10,1');
            Route::apiResource('products', SellerProductController::class);
            Route::post('/products/{product}/promotion', [SellerProductController::class, 'promote']);
            Route::delete('/products/{product}/promotion', [SellerProductController::class, 'unpromote']);
            Route::get('/restock', SellerRestockController::class);
            Route::get('/orders', [SellerOrderController::class, 'index']);
            Route::get('/payouts', [SellerPayoutController::class, 'index']);
            Route::post('/orders/{order}/confirm', [SellerOrderController::class, 'confirm']);
            Route::post('/orders/{order}/ready', [SellerOrderController::class, 'ready']);
            Route::post('/products/{product}/images', [ProductImageController::class, 'store']);
            Route::put('/products/{product}/images/order', [ProductImageController::class, 'reorder']);
            Route::delete('/products/{product}/images/{image}', [ProductImageController::class, 'destroy']);
        });

        Route::prefix('admin')->middleware('role:admin')->group(function () {
            Route::get('/dashboard', [AdminDashboardController::class, 'show']);
            Route::get('/reports/{type}', [AdminReportController::class, 'show']);

            Route::get('/shops', [AdminShopController::class, 'index']);
            Route::get('/shops/{shop}', [AdminShopController::class, 'show']);
            Route::post('/shops/{shop}/approve', [AdminShopController::class, 'approve']);
            Route::post('/shops/{shop}/reject', [AdminShopController::class, 'reject']);
            Route::post('/shops/{shop}/suspend', [AdminShopController::class, 'suspend']);
            Route::get('/shops/{shop}/contract', [AdminShopController::class, 'contract']);
            Route::get('/shops/{shop}/identity/{file}', [AdminShopController::class, 'identityFile'])->whereIn('file', ['front', 'back', 'selfie']);

            Route::get('/products', [AdminProductController::class, 'index']);
            Route::post('/products/{product}/approve', [AdminProductController::class, 'approve']);
            Route::post('/products/{product}/reject', [AdminProductController::class, 'reject']);

            // produits saisis par l'équipe pour le compte d'une boutique
            Route::get('/shops/{shop}/products', [AdminShopProductController::class, 'index']);
            Route::post('/shops/{shop}/products', [AdminShopProductController::class, 'store']);
            Route::get('/products-import/template', [AdminShopProductController::class, 'importTemplate']);
            Route::post('/shops/{shop}/products/import', [AdminShopProductController::class, 'import'])->middleware('throttle:10,1');
            Route::get('/products/{product}', [AdminShopProductController::class, 'show']);
            Route::put('/products/{product}', [AdminShopProductController::class, 'update']);
            Route::post('/products/{product}/images', [AdminProductImageController::class, 'store']);
            Route::put('/products/{product}/images/order', [AdminProductImageController::class, 'reorder']);
            Route::delete('/products/{product}/images/{image}', [AdminProductImageController::class, 'destroy']);

            Route::apiResource('categories', AdminCategoryController::class)->except('show');
            Route::get('/banners', [AdminBannerController::class, 'index']);
            Route::post('/banners', [AdminBannerController::class, 'store']);
            // POST aussi pour la modification : un formulaire avec image ne passe pas en PUT (multipart)
            Route::post('/banners/{banner}', [AdminBannerController::class, 'update']);
            Route::delete('/banners/{banner}', [AdminBannerController::class, 'destroy']);

            Route::get('/delivery-zones', [AdminDeliveryZoneController::class, 'index']);
            Route::post('/delivery-zones', [AdminDeliveryZoneController::class, 'store']);
            Route::patch('/delivery-zones/{zone}', [AdminDeliveryZoneController::class, 'update']);
            Route::delete('/delivery-zones/{zone}', [AdminDeliveryZoneController::class, 'destroy']);
            Route::post('/orders/{order}/eta', [AdminOrderController::class, 'eta']);
            Route::get('/orders', [AdminOrderController::class, 'index']);
            Route::get('/orders/{order}', [AdminOrderController::class, 'show']);
            Route::post('/orders/{order}/assign', [AdminOrderController::class, 'assign']);
            Route::post('/orders/{order}/cancel', [AdminOrderController::class, 'cancel']);
            Route::get('/couriers', [AdminCourierController::class, 'index']);
            Route::get('/couriers/{courier}', [AdminCourierController::class, 'show']);
            Route::post('/couriers', [AdminOrderController::class, 'storeCourier']);
            Route::post('/users/{user}/password', AdminUserPasswordController::class)->middleware('throttle:20,1');
            Route::get('/team', [AdminTeamController::class, 'index']);
            Route::post('/team', [AdminTeamController::class, 'store'])->middleware('throttle:20,1');
            Route::post('/team/{user}/deactivate', [AdminTeamController::class, 'deactivate']);
            Route::post('/team/{user}/activate', [AdminTeamController::class, 'activate']);
            Route::post('/sellers', [AdminSellerAccountController::class, 'store'])->middleware('throttle:20,1');
            Route::get('/deliveries/pending-cash', [AdminOrderController::class, 'pendingCash']);
            Route::get('/cash/daily', [AdminCashController::class, 'daily']);
            Route::post('/cash/reconcile-day', [AdminCashController::class, 'reconcileDay']);
            Route::post('/deliveries/{delivery}/reconcile', [AdminOrderController::class, 'reconcile']);
            Route::get('/payouts/balances', [AdminPayoutController::class, 'balances']);
            Route::get('/payouts', [AdminPayoutController::class, 'index']);
            Route::post('/payouts', [AdminPayoutController::class, 'store']);
            Route::post('/payouts/{payout}/pay', [AdminPayoutController::class, 'pay']);
            Route::delete('/payouts/{payout}', [AdminPayoutController::class, 'destroy']);
            Route::get('/reviews', [AdminReviewController::class, 'index']);
            Route::post('/reviews/{review}/hide', [AdminReviewController::class, 'hide']);
            Route::post('/reviews/{review}/publish', [AdminReviewController::class, 'publish']);
        });

        Route::prefix('courier')->middleware('role:courier')->group(function () {
            Route::get('/deliveries', [CourierDeliveryController::class, 'index']);
            Route::get('/cash', [CourierDeliveryController::class, 'cash']);
            Route::get('/deliveries/{delivery}', [CourierDeliveryController::class, 'show']);
            Route::post('/deliveries/{delivery}/pickup', [CourierDeliveryController::class, 'pickUp']);
            Route::post('/deliveries/{delivery}/deliver', [CourierDeliveryController::class, 'deliver']);
            Route::post('/deliveries/{delivery}/fail', [CourierDeliveryController::class, 'fail']);
        });
    });
});
