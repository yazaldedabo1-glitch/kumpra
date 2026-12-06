<?php

namespace App\Services\Payments;

use App\Contracts\OrangeMoneyGateway;
use App\Models\Order;
use App\Models\Payment;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Str;

/**
 * Orange Money simulé (développement, démo, tests) : la « page de paiement » est /simulador/orange-money/{token}
 * sur ce serveur, où l'on choisit « payer » ou « refuser ». Aucune vraie transaction.
 */
class FakeOrangeMoney implements OrangeMoneyGateway
{
    public function initiate(Order $order, Payment $payment, string $notifyUrl, string $returnUrl): OrangeMoneySession
    {
        $payToken = 'fake_'.Str::random(32);
        Cache::put(self::key($payToken), 'INITIATED', now()->addDay());
        Cache::put(self::key($payToken).':return', $returnUrl, now()->addDay());

        return new OrangeMoneySession($payToken, url('/simulador/orange-money/'.$payToken), Str::random(32));
    }

    public function status(Order $order, Payment $payment): string
    {
        return Cache::get(self::key((string) $payment->provider_reference), 'EXPIRED');
    }

    /** Utilisé par la page du simulateur. */
    public static function settle(string $payToken, bool $success): void
    {
        Cache::put(self::key($payToken), $success ? 'SUCCESS' : 'FAILED', now()->addDay());
    }

    public static function returnUrl(string $payToken): ?string
    {
        return Cache::get(self::key($payToken).':return');
    }

    private static function key(string $payToken): string
    {
        return 'fake_orange_money:'.$payToken;
    }
}
