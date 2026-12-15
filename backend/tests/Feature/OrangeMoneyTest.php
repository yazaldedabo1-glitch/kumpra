<?php

namespace Tests\Feature;

use App\Contracts\OrangeMoneyGateway;
use App\Contracts\SmsSender;
use App\Enums\OrderStatus;
use App\Enums\PaymentStatus;
use App\Models\Address;
use App\Models\Order;
use App\Models\Product;
use App\Models\ProductVariant;
use App\Models\Shop;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request as HttpRequest;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class OrangeMoneyTest extends TestCase
{
    use RefreshDatabase;

    private array $sent = [];

    private User $customer;

    private Shop $shop;

    private ProductVariant $variant;

    protected function setUp(): void
    {
        parent::setUp();
        config(['kumpra.payments.orange_money_driver' => 'fake']);

        $this->app->instance(SmsSender::class, new class($this->sent) implements SmsSender
        {
            public function __construct(private array &$sent) {}

            public function send(string $phone, string $message): void
            {
                $this->sent[] = compact('phone', 'message');
            }
        });

        $this->customer = User::factory()->create();
        $this->shop = Shop::factory()->verified()->create();
        $this->variant = ProductVariant::factory()->for(Product::factory()->for($this->shop))->create(['price' => 20000, 'stock' => 3]);
    }

    private function placeOrangeMoneyOrder(): array
    {
        $address = Address::factory()->for($this->customer)->create(['latitude' => 11.86, 'longitude' => -15.6]);
        Sanctum::actingAs($this->customer);
        $this->postJson('/api/v1/cart/items', ['variant_id' => $this->variant->id, 'quantity' => 2])->assertOk();

        $response = $this->postJson('/api/v1/orders', ['address_id' => $address->id, 'payment_method' => 'orange_money'])
            ->assertCreated()
            ->assertJsonPath('data.payment_method', 'orange_money')
            ->assertJsonPath('data.payment.status', 'pending');

        return $response->json('data');
    }

    private function token(string $paymentUrl): string
    {
        return basename(parse_url($paymentUrl, PHP_URL_PATH));
    }

    public function test_checkout_creates_a_payment_request_and_waits_before_telling_sellers(): void
    {
        $order = $this->placeOrangeMoneyOrder();

        $this->assertStringContainsString('/simulador/orange-money/fake_', $order['payment']['payment_url']);
        $this->assertSame(41000, $order['payment']['amount']); // 2 × 20 000 + 1 000 de livraison
        $this->assertSame(0, Order::first()->deliveries()->first()->cash_to_collect);
        $this->assertSame([], $this->sent, 'ni le client ni le vendeur ne sont prévenus avant le paiement');
        $this->assertSame(1, $this->variant->fresh()->stock, 'le stock est réservé pendant le paiement');
    }

    public function test_paying_on_the_simulator_marks_the_order_paid_and_notifies(): void
    {
        $order = $this->placeOrangeMoneyOrder();
        $token = $this->token($order['payment']['payment_url']);

        $this->get('/simulador/orange-money/'.$token)->assertOk()->assertSee('41 000 FCFA')->assertSee('Pagar');
        $this->post('/simulador/orange-money/'.$token, ['result' => 'pay'])->assertOk()->assertSee('Pagamento aceite');

        $payment = Order::first()->payments()->first();
        $this->assertSame(PaymentStatus::Paid, $payment->status);
        $this->assertNotNull($payment->paid_at);
        $this->assertStringStartsWith('SIM', $payment->provider_payload['txnid']);

        // client, vendeur, puis alerte de stock bas (3 → 1) envoyée seulement une fois la vente payée
        $this->assertCount(3, $this->sent);
        $this->assertStringContainsString('Orange Money', $this->sent[0]['message']);
        $this->assertSame($this->shop->phone, $this->sent[1]['phone']);
        $this->assertSame($this->shop->phone, $this->sent[2]['phone']);
        $this->assertStringContainsString('restam 1', $this->sent[2]['message']);

        $this->getJson('/api/v1/orders/'.$order['reference'])
            ->assertJsonPath('data.payment.status', 'paid')
            ->assertJsonPath('data.payment.payment_url', null);

        // une notification répétée ne renvoie pas les SMS
        $this->postJson('/api/v1/payments/orange-money/notify', ['notif_token' => $payment->provider_payload['notif_token'], 'status' => 'SUCCESS'])->assertOk();
        $this->assertCount(3, $this->sent);
    }

    public function test_a_forged_notification_does_not_mark_the_order_paid(): void
    {
        $order = $this->placeOrangeMoneyOrder();
        $payment = Order::first()->payments()->first();

        // jeton inconnu
        $this->postJson('/api/v1/payments/orange-money/notify', ['notif_token' => 'faux', 'status' => 'SUCCESS'])
            ->assertOk()->assertJsonPath('known', false);

        // bon jeton mais Orange dit que rien n'est payé : le statut est relu chez Orange
        $this->postJson('/api/v1/payments/orange-money/notify', ['notif_token' => $payment->provider_payload['notif_token'], 'status' => 'SUCCESS'])
            ->assertOk()->assertJsonPath('known', true);

        $this->assertSame(PaymentStatus::Pending, $payment->fresh()->status);
        $this->getJson('/api/v1/orders/'.$order['reference'])->assertJsonPath('data.payment.status', 'pending');
    }

    public function test_refused_payment_cancels_the_order_and_returns_stock(): void
    {
        $order = $this->placeOrangeMoneyOrder();
        $this->post('/simulador/orange-money/'.$this->token($order['payment']['payment_url']), ['result' => 'refuse'])->assertSee('recusado');

        $this->assertSame(OrderStatus::Cancelled, Order::first()->status);
        $this->assertSame('payment_failed', Order::first()->cancellation_reason);
        $this->assertSame(3, $this->variant->fresh()->stock);
    }

    public function test_unpaid_orders_expire_after_the_delay(): void
    {
        $this->placeOrangeMoneyOrder();

        $this->artisan('kumpra:expire-payments')->assertSuccessful();
        $this->assertSame(OrderStatus::Pending, Order::first()->status, 'pas encore expiré');

        $this->travel(31)->minutes();
        $this->artisan('kumpra:expire-payments')->expectsOutput('1 paiement(s) expiré(s).')->assertSuccessful();

        $this->assertSame(OrderStatus::Cancelled, Order::first()->status);
        $this->assertSame(3, $this->variant->fresh()->stock);
    }

    public function test_unpaid_orange_money_order_cannot_be_given_to_a_courier(): void
    {
        $order = $this->placeOrangeMoneyOrder();
        Order::first()->update(['status' => OrderStatus::Confirmed]);

        Sanctum::actingAs(User::factory()->admin()->create());
        $courier = User::factory()->courier()->create();

        $this->postJson("/api/v1/admin/orders/{$order['reference']}/assign", ['courier_id' => $courier->id])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('order');
    }

    public function test_simulator_is_closed_with_the_real_driver(): void
    {
        $order = $this->placeOrangeMoneyOrder();
        config(['kumpra.payments.orange_money_driver' => 'orange']);

        $this->get('/simulador/orange-money/'.$this->token($order['payment']['payment_url']))->assertNotFound();
    }

    public function test_real_driver_calls_the_orange_web_payment_api(): void
    {
        config([
            'kumpra.payments.orange_money_driver' => 'orange',
            'kumpra.payments.return_url' => 'https://kumpra.gw/encomenda',
            'services.orange_money' => [
                'client_id' => 'id', 'client_secret' => 'secret', 'merchant_key' => 'mk',
                'base_url' => 'https://api.orange.com', 'webpay_path' => '/orange-money-webpay/dev/v1',
                'currency' => 'OUV', 'lang' => 'fr',
            ],
        ]);
        $this->app->forgetInstance(OrangeMoneyGateway::class);
        Http::fake([
            'api.orange.com/oauth/v3/token' => Http::response(['access_token' => 'at', 'expires_in' => 3600]),
            'api.orange.com/orange-money-webpay/dev/v1/webpayment' => Http::response(['status' => 201, 'pay_token' => 'pt', 'payment_url' => 'https://webpayment-ow-sb.orange-money.com/payment/pay_token/pt', 'notif_token' => 'nt'], 201),
            'api.orange.com/orange-money-webpay/dev/v1/transactionstatus' => Http::response(['status' => 'SUCCESS', 'txnid' => 'MP123']),
        ]);

        $order = $this->placeOrangeMoneyOrder();
        $this->assertSame('https://webpayment-ow-sb.orange-money.com/payment/pay_token/pt', $order['payment']['payment_url']);

        Http::assertSent(fn (HttpRequest $r) => str_ends_with($r->url(), '/webpayment')
            && $r->hasHeader('Authorization', 'Bearer at')
            && $r['merchant_key'] === 'mk'
            && $r['currency'] === 'OUV'
            && $r['amount'] === 41000
            && $r['order_id'] === $order['reference'].'-'.Order::first()->payments()->first()->id
            && $r['return_url'] === 'https://kumpra.gw/encomenda'
            && str_ends_with($r['notif_url'], '/api/v1/payments/orange-money/notify'));

        $this->postJson('/api/v1/payments/orange-money/notify', ['notif_token' => 'nt', 'status' => 'SUCCESS', 'txnid' => 'MP123'])->assertOk();

        Http::assertSent(fn (HttpRequest $r) => str_ends_with($r->url(), '/transactionstatus') && $r['pay_token'] === 'pt');
        $this->assertSame(PaymentStatus::Paid, Order::first()->payments()->first()->status);
        $this->assertSame('MP123', Order::first()->payments()->first()->provider_payload['txnid']);
    }
}
