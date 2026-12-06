<?php

namespace App\Http\Controllers\Api\V1;

use App\Enums\ReviewStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\ReviewResource;
use App\Models\OrderItem;
use App\Models\Product;
use App\Models\ProductVariant;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Validation\ValidationException;

/** Avis clients : seulement après une livraison (achat vérifié), un avis par article commandé. */
class ReviewController extends Controller
{
    public function index(string $slug): AnonymousResourceCollection
    {
        $product = Product::visible()->where('slug', $slug)->firstOrFail();

        return ReviewResource::collection(
            $product->reviews()->where('status', ReviewStatus::Published)->with('author')->latest('id')->paginate(10)
        );
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'order_item_id' => ['required', 'integer'],
            'rating' => ['required', 'integer', 'between:1,5'],
            'comment' => ['nullable', 'string', 'max:1000'],
        ]);

        $item = OrderItem::with(['order', 'review'])->find($data['order_item_id']);
        if (! $item || $item->order->user_id !== $request->user()->id) {
            abort(404);
        }
        if ($item->order->status->value !== 'delivered') {
            throw ValidationException::withMessages(['order_item_id' => __('orders.review_not_delivered')]);
        }
        if ($item->review) {
            throw ValidationException::withMessages(['order_item_id' => __('orders.review_exists')]);
        }

        $productId = ProductVariant::withTrashed()->whereKey($item->product_variant_id)->value('product_id');
        $review = $item->review()->create([
            'user_id' => $request->user()->id,
            'product_id' => $productId,
            'rating' => $data['rating'],
            'comment' => isset($data['comment']) ? trim($data['comment']) ?: null : null,
            'status' => ReviewStatus::Published,
        ]);

        return (new ReviewResource($review->load('author')))
            ->additional(['message' => __('orders.review_thanks')])
            ->response()
            ->setStatusCode(201);
    }
}
