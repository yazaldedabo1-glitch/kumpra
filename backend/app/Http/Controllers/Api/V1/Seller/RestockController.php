<?php

namespace App\Http\Controllers\Api\V1\Seller;

use App\Enums\OrderItemStatus;
use App\Enums\ProductStatus;
use App\Http\Controllers\Controller;
use App\Models\ProductVariant;
use App\Models\Shop;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Espace vendeur : variantes à réapprovisionner (stock au seuil d'alerte ou épuisé),
 * les plus urgentes d'abord, avec les ventes des 30 derniers jours pour aider à commander.
 */
class RestockController extends Controller
{
    public function __invoke(Request $request): JsonResponse
    {
        $shop = $this->shop($request);
        $threshold = (int) config('kumpra.orders.low_stock_threshold');

        $variants = ProductVariant::query()
            ->whereHas('product', fn ($q) => $q->where('shop_id', $shop->id)->where('status', '!=', ProductStatus::Archived))
            ->where('stock', '<=', $threshold)
            ->with('product:id,name,slug,status')
            ->withSum(['orderItems as sold_30d' => fn ($q) => $q
                ->where('status', '!=', OrderItemStatus::Cancelled)
                ->where('created_at', '>=', now()->subDays(30)),
            ], 'quantity')
            ->orderBy('stock')
            ->orderByDesc('sold_30d')
            ->limit(50)
            ->get();

        return response()->json([
            'threshold' => $threshold,
            'data' => $variants->map(fn (ProductVariant $v) => [
                'variant_id' => $v->id,
                'product_id' => $v->product_id,
                'product_name' => $v->product->name,
                'product_status' => $v->product->status,
                'attributes' => $v->attributes,
                'stock' => $v->stock,
                'sold_30d' => (int) $v->sold_30d,
            ])->values(),
        ]);
    }

    private function shop(Request $request): Shop
    {
        $shop = $request->user()->shops()->first();
        abort_if($shop === null, 403, __('catalog.no_shop'));
        abort_unless($shop->isVerified(), 403, __('catalog.shop_not_verified'));

        return $shop;
    }
}
