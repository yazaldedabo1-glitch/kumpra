<?php

namespace App\Http\Controllers\Api\V1\Seller;

use App\Http\Controllers\Controller;
use App\Http\Resources\PayoutResource;
use App\Models\Payout;
use App\Services\PayoutService;
use Illuminate\Http\Request;

/** Espace vendeur : solde à recevoir de Kumpra et historique des reversements. */
class PayoutController extends Controller
{
    public function __construct(private PayoutService $payouts) {}

    public function index(Request $request): array
    {
        $shop = $request->user()->shops()->first();
        abort_unless($shop?->isVerified(), 403, __('catalog.shop_not_verified'));

        $balance = $this->payouts->balances($shop->id)->first();
        $history = Payout::where('shop_id', $shop->id)->withCount('orderItems')->latest('id')->limit(50)->get();

        return [
            'data' => [
                'balance' => [
                    'net' => $balance['net'] ?? 0,
                    'gross' => $balance['gross'] ?? 0,
                    'commission' => $balance['commission'] ?? 0,
                    'awaiting_cash' => $balance['awaiting_cash'] ?? 0,
                    'pending_payouts' => (int) $history->where('status.value', 'pending')->sum('net_amount'),
                ],
                'payouts' => PayoutResource::collection($history)->resolve($request),
            ],
        ];
    }
}
