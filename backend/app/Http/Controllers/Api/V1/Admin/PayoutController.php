<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\PayoutStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\PayoutResource;
use App\Models\Payout;
use App\Models\Shop;
use App\Services\PayoutService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;
use Illuminate\Validation\Rule;

/** Dashboard admin : ce que Kumpra doit à chaque boutique, et les reversements faits. */
class PayoutController extends Controller
{
    public function __construct(private PayoutService $payouts) {}

    public function balances(): array
    {
        return ['data' => $this->payouts->balances()->all()];
    }

    public function index(Request $request): AnonymousResourceCollection
    {
        $request->validate(['status' => ['nullable', Rule::enum(PayoutStatus::class)], 'shop_id' => ['nullable', 'integer']]);

        return PayoutResource::collection(
            Payout::with('shop')->withCount('orderItems')
                ->when($request->status, fn ($q, $status) => $q->where('status', $status))
                ->when($request->shop_id, fn ($q, $id) => $q->where('shop_id', $id))
                ->latest('id')
                ->paginate(20)
        );
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate(['shop_id' => ['required', 'integer', 'exists:shops,id']]);
        $payout = $this->payouts->create(Shop::findOrFail($data['shop_id']));

        return (new PayoutResource($payout->load('shop')->loadCount('orderItems')))->response()->setStatusCode(201);
    }

    public function pay(Request $request, Payout $payout): PayoutResource
    {
        $data = $request->validate([
            'method' => ['required', Rule::in(['cash', 'orange_money'])],
            'reference' => ['nullable', 'string', 'max:100', Rule::requiredIf($request->input('method') === 'orange_money')],
        ]);

        return new PayoutResource($this->payouts->markPaid($payout, $data['method'], $data['reference'] ?? null)->load('shop')->loadCount('orderItems'));
    }

    public function destroy(Payout $payout): Response
    {
        $this->payouts->cancel($payout);

        return response()->noContent();
    }
}
