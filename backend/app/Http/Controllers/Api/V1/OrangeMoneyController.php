<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Payment;
use App\Services\Payments\FakeOrangeMoney;
use App\Services\PaymentService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

/** Notification d'Orange Money, et page de paiement simulée hors production. */
class OrangeMoneyController extends Controller
{
    public function __construct(private PaymentService $payments) {}

    /**
     * Appelée par Orange : { status, notif_token, txnid }. On répond toujours 200 pour qu'Orange ne réessaie pas
     * sans fin ; le statut réel est relu chez Orange avant toute mise à jour.
     */
    public function notify(Request $request): JsonResponse
    {
        $data = $request->validate([
            'notif_token' => ['required', 'string', 'max:255'],
            'status' => ['nullable', 'string', 'max:30'],
            'txnid' => ['nullable', 'string', 'max:100'],
        ]);

        $payment = $this->payments->handleNotification($data);

        return response()->json(['received' => true, 'known' => $payment !== null]);
    }

    /** Page de paiement simulée (pilote ORANGE_MONEY_DRIVER=fake, jamais en production). */
    public function simulator(string $token): Response
    {
        $payment = $this->simulated($token);

        return response()->view('orange-money-simulator', [
            'payment' => $payment,
            'token' => $token,
            'reference' => $payment->order->reference,
        ]);
    }

    public function simulate(Request $request, string $token): RedirectResponse|Response
    {
        $payment = $this->simulated($token);
        $success = $request->input('result') === 'pay';

        FakeOrangeMoney::settle($token, $success);
        $this->payments->handleNotification([
            'notif_token' => $payment->provider_payload['notif_token'] ?? '',
            'status' => $success ? 'SUCCESS' : 'FAILED',
            'txnid' => $success ? 'SIM'.random_int(100000, 999999) : null,
        ]);

        $return = FakeOrangeMoney::returnUrl($token);

        return $return && $return !== url('/')
            ? redirect()->away($return)
            : response()->view('orange-money-simulator', ['payment' => $payment->fresh(), 'token' => $token, 'reference' => $payment->order->reference]);
    }

    private function simulated(string $token): Payment
    {
        abort_if(app()->isProduction() || config('kumpra.payments.orange_money_driver') !== 'fake', 404);

        return Payment::with('order')->where('provider_reference', $token)->firstOrFail();
    }
}
