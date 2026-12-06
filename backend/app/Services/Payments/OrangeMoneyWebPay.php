<?php

namespace App\Services\Payments;

use App\Contracts\OrangeMoneyGateway;
use App\Models\Order;
use App\Models\Payment;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use RuntimeException;

/**
 * API « Orange Money Web Payment / M Payment » (developer.orange.com/apis/om-webpay).
 * Jeton OAuth (client credentials) gardé en cache, puis /webpayment et /transactionstatus.
 * Bac à sable : chemin /orange-money-webpay/dev/v1 et devise OUV ; production : chemin du pays et XOF.
 */
class OrangeMoneyWebPay implements OrangeMoneyGateway
{
    public function __construct(private array $config) {}

    public function initiate(Order $order, Payment $payment, string $notifyUrl, string $returnUrl): OrangeMoneySession
    {
        $response = $this->api()->post($this->config['webpay_path'].'/webpayment', [
            'merchant_key' => $this->config['merchant_key'],
            'currency' => $this->config['currency'],
            'order_id' => $this->orderId($order, $payment),
            'amount' => $payment->amount,
            'return_url' => $returnUrl,
            'cancel_url' => $returnUrl,
            'notif_url' => $notifyUrl,
            'lang' => $this->config['lang'],
            'reference' => 'Kumpra',
        ]);

        if (! $response->successful() || ! $response->json('payment_url')) {
            throw new RuntimeException('Orange Money webpayment: HTTP '.$response->status().' '.$response->body());
        }

        return new OrangeMoneySession($response->json('pay_token'), $response->json('payment_url'), $response->json('notif_token'));
    }

    public function status(Order $order, Payment $payment): string
    {
        $response = $this->api()->post($this->config['webpay_path'].'/transactionstatus', [
            'order_id' => $this->orderId($order, $payment),
            'amount' => $payment->amount,
            'pay_token' => $payment->provider_reference,
        ]);

        if (! $response->successful()) {
            throw new RuntimeException('Orange Money transactionstatus: HTTP '.$response->status());
        }

        return strtoupper((string) $response->json('status'));
    }

    /** Une tentative de paiement = un order_id unique chez Orange. */
    private function orderId(Order $order, Payment $payment): string
    {
        return $order->reference.'-'.$payment->id;
    }

    private function api()
    {
        return Http::baseUrl($this->config['base_url'])
            ->withToken($this->token())
            ->acceptJson()
            ->asJson()
            ->timeout(20);
    }

    private function token(): string
    {
        return Cache::remember('orange_money_token', now()->addMinutes(50), function () {
            $response = Http::baseUrl($this->config['base_url'])
                ->withBasicAuth($this->config['client_id'], $this->config['client_secret'])
                ->acceptJson()
                ->asForm()
                ->timeout(20)
                ->post('/oauth/v3/token', ['grant_type' => 'client_credentials']);

            if (! $response->successful() || ! $response->json('access_token')) {
                throw new RuntimeException('Orange Money oauth: HTTP '.$response->status());
            }

            return $response->json('access_token');
        });
    }
}
