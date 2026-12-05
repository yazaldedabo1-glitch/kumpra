<?php

namespace App\Http\Controllers\Api\V1\Seller;

use App\Http\Controllers\Controller;
use App\Models\Order;
use Illuminate\Http\Request;
use Illuminate\Pagination\LengthAwarePaginator;

/** Espace vendeur : commandes reçues (seulement les articles de sa boutique). */
class OrderController extends Controller
{
    public function index(Request $request): LengthAwarePaginator
    {
        $shop = $request->user()->shops()->first();
        abort_unless($shop?->isVerified(), 403, __('catalog.shop_not_verified'));

        return Order::whereHas('items', fn ($q) => $q->where('shop_id', $shop->id))
            ->with(['items' => fn ($q) => $q->where('shop_id', $shop->id)])
            ->latest('id')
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
}
