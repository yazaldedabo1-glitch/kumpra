<?php

namespace App\Http\Controllers\Api\V1\Seller;

use App\Enums\OrderItemStatus;
use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Models\Shop;
use App\Services\DeliveryService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Pagination\LengthAwarePaginator;

/** Espace vendeur : commandes reçues (seulement les articles de sa boutique). */
class OrderController extends Controller
{
    public function __construct(private DeliveryService $deliveries) {}

    public function index(Request $request): LengthAwarePaginator
    {
        $shop = $this->shop($request);

        // ?to_handle=1 : seulement les commandes où le vendeur a encore à confirmer ou préparer, les plus anciennes d'abord
        $toHandle = $request->boolean('to_handle');

        return Order::whereHas('items', fn ($q) => $q->where('shop_id', $shop->id)
            ->when($toHandle, fn ($q) => $q->whereIn('status', [OrderItemStatus::Pending, OrderItemStatus::Confirmed])))
            ->with(['items' => fn ($q) => $q->where('shop_id', $shop->id)])
            ->when($toHandle, fn ($q) => $q->oldest('id'), fn ($q) => $q->latest('id'))
            ->paginate(20)
            ->through(fn (Order $order) => [
                'reference' => $order->reference,
                'status' => $order->status,
                'payment_method' => $order->payment_method,
                'delivery_neighborhood' => $order->delivery_neighborhood,
                'items' => $order->items->map->only(['id', 'product_name', 'variant_attributes', 'unit_price', 'quantity', 'line_total', 'status']),
                'shop_total' => $order->items->sum('line_total'),
                'commission' => $order->items->sum('commission_amount'),
                'net' => $order->items->sum('line_total') - $order->items->sum('commission_amount'),
                'created_at' => $order->created_at,
            ]);
    }

    /** Le vendeur accepte la commande (ses articles). */
    public function confirm(Request $request, Order $order): JsonResponse
    {
        return $this->updateItems($request, $order, OrderItemStatus::Confirmed);
    }

    /** Les articles sont emballés et prêts pour le livreur. */
    public function ready(Request $request, Order $order): JsonResponse
    {
        return $this->updateItems($request, $order, OrderItemStatus::Ready);
    }

    private function updateItems(Request $request, Order $order, OrderItemStatus $status): JsonResponse
    {
        $shop = $this->shop($request);
        abort_unless($order->items()->where('shop_id', $shop->id)->exists(), 404);

        $order = $this->deliveries->updateShopItems($order->load(['items', 'customer']), $shop, $status);

        return response()->json([
            'reference' => $order->reference,
            'status' => $order->status,
            'items' => $order->items->where('shop_id', $shop->id)->map->only(['id', 'product_name', 'quantity', 'status'])->values(),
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
