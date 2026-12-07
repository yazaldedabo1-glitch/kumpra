<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\ShopStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\ShopResource;
use App\Models\Shop;
use App\Services\ShopReviewService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Validation\Rule;

/** Dashboard admin : validation des vendeurs. */
class ShopController extends Controller
{
    public function __construct(private ShopReviewService $review) {}

    public function index(Request $request): AnonymousResourceCollection
    {
        $request->validate([
            'status' => ['nullable', Rule::enum(ShopStatus::class)],
            'search' => ['nullable', 'string', 'max:100'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:200'],
        ]);

        $shops = Shop::with('owner')
            ->when($request->status, fn ($q, $status) => $q->where('status', $status))
            ->when($request->search, fn ($q, $search) => $q->where(fn ($q) => $q
                ->where('name', 'like', "%{$search}%")
                ->orWhere('phone', 'like', "%{$search}%")))
            ->oldest() // les plus anciennes demandes d'abord
            ->paginate($request->integer('per_page', 20)); // liste déroulante « boutique » : jusqu'à 200

        return ShopResource::collection($shops);
    }

    public function show(Shop $shop): ShopResource
    {
        return new ShopResource($shop->load('owner'));
    }

    public function approve(Request $request, Shop $shop): ShopResource
    {
        return new ShopResource($this->review->approve($shop, $request->user())->load('owner'));
    }

    public function reject(Request $request, Shop $shop): ShopResource
    {
        $data = $request->validate(['reason' => ['required', 'string', 'max:255']]);

        return new ShopResource($this->review->reject($shop, $data['reason'])->load('owner'));
    }

    public function suspend(Request $request, Shop $shop): ShopResource
    {
        $data = $request->validate(['reason' => ['required', 'string', 'max:255']]);

        return new ShopResource($this->review->suspend($shop, $data['reason'])->load('owner'));
    }
}
