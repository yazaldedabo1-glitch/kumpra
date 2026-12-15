<?php

namespace Tests\Feature;

use App\Contracts\SmsSender;
use App\Enums\OrderStatus;
use App\Enums\ProductStatus;
use App\Models\Address;
use App\Models\Order;
use App\Models\Product;
use App\Models\ProductVariant;
use App\Models\Shop;
use App\Models\User;
use App\Services\CheckoutService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Testing\TestResponse;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CheckoutTest extends TestCase
{
    use RefreshDatabase;

    private array $sent = [];

    private User $customer;

    private Address $address;

    protected function setUp(): void
    {
        parent::setUp();

        $this->app->instance(SmsSender::class, new class($this->sent) implements SmsSender
        {
            public function __construct(private array &$sent) {}

            public function send(string $phone, string $message): void
            {
                $this->sent[] = compact('phone', 'message');
            }
        });

        $this->customer = User::factory()->create();
        $this->address = Address::factory()->for($this->customer)->create(['latitude' => 11.8636, 'longitude' => -15.5977]);
        Sanctum::actingAs($this->customer);
    }

    private function variant(int $price = 10000, int $stock = 5, ?Shop $shop = null, array $commission = []): ProductVariant
    {
        $shop ??= Shop::factory()->verified()->create($commission);
        $product = Product::factory()->for($shop)->create();

        return ProductVariant::factory()->for($product)->create(['price' => $price, 'stock' => $stock]);
    }

    private function checkout(array $data = [], array $headers = []): TestResponse
    {
        return $this->postJson('/api/v1/orders', $data + [
            'address_id' => $this->address->id,
            'payment_method' => 'cash_on_delivery',
        ], $headers);
    }

    public function test_address_is_created_with_gps_landmark_and_zone_flag(): void
    {
        $this->postJson('/api/v1/addresses', [
            'neighborhood' => 'Bairro Militar',
            'landmark' => 'Atrás da escola, casa amarela',
            'latitude' => 11.8770,
            'longitude' => -15.6030,
            'whatsapp' => '966112233',
        ])->assertCreated()
            ->assertJsonPath('data.phone', $this->customer->phone)
            ->assertJsonPath('data.whatsapp', '+245966112233')
            ->assertJsonPath('data.deliverable', true);

        $this->postJson('/api/v1/addresses', [
            'neighborhood' => 'Gabu',
            'landmark' => 'Perto do mercado',
            'latitude' => 12.2800,
            'longitude' => -14.2200,
        ])->assertCreated()->assertJsonPath('data.deliverable', false);

        $this->postJson('/api/v1/addresses', ['neighborhood' => 'Paris', 'landmark' => 'Tour Eiffel', 'latitude' => 48.85, 'longitude' => 2.35])
            ->assertJsonValidationErrors(['latitude', 'longitude']);
    }

    public function test_cart_groups_items_by_shop_with_delivery_fee(): void
    {
        $a = $this->variant(10000);
        $b = $this->variant(2500);

        $this->postJson('/api/v1/cart/items', ['variant_id' => $a->id, 'quantity' => 2])->assertOk();
        $this->postJson('/api/v1/cart/items', ['variant_id' => $a->id])->assertOk();
        $this->postJson('/api/v1/cart/items', ['variant_id' => $b->id])
            ->assertOk()
            ->assertJsonCount(2, 'data.shops')
            ->assertJsonPath('data.items_count', 4)
            ->assertJsonPath('data.subtotal', 32500)
            ->assertJsonPath('data.delivery_fee', 1500); // 1000 + 500 pour la 2e boutique
    }

    public function test_cannot_add_more_than_stock_or_unavailable_product(): void
    {
        $variant = $this->variant(stock: 2);
        $this->postJson('/api/v1/cart/items', ['variant_id' => $variant->id, 'quantity' => 3])->assertJsonValidationErrors('quantity');

        $hidden = $this->variant();
        $hidden->product->update(['status' => ProductStatus::PendingReview]);
        $this->postJson('/api/v1/cart/items', ['variant_id' => $hidden->id])->assertJsonValidationErrors('variant_id');
    }

    public function test_multi_vendor_checkout_creates_order_split_by_shop(): void
    {
        $a = $this->variant(10000, 5, commission: ['commission_bps' => 1500]);
        $b = $this->variant(2500, 5);
        $this->postJson('/api/v1/cart/items', ['variant_id' => $a->id, 'quantity' => 2]);
        $this->postJson('/api/v1/cart/items', ['variant_id' => $b->id, 'quantity' => 1]);

        $response = $this->checkout(['notes' => 'Ligar antes'])
            ->assertCreated()
            ->assertJsonPath('data.status', 'pending')
            ->assertJsonPath('data.subtotal', 22500)
            ->assertJsonPath('data.delivery_fee', 1500)
            ->assertJsonPath('data.total', 24000)
            ->assertJsonPath('data.delivery.cash_to_collect', 24000)
            ->assertJsonPath('data.delivery_address.landmark', $this->address->landmark)
            ->assertJsonCount(2, 'data.shops');

        $this->assertMatchesRegularExpression('/^KP-[2-9A-HJ-NP-Z]{6}$/', $response->json('data.reference'));

        $order = Order::first();
        $this->assertSame([3000, 250], $order->items->sortBy('id')->pluck('commission_amount')->all()); // 15 % et 10 % par défaut
        $this->assertSame(3, $a->fresh()->stock);
        $this->assertSame(4, $b->fresh()->stock);
        $this->assertSame(0, $this->customer->cart->items()->count());
        $this->assertSame('pending', $order->payments->first()->status->value);

        // SMS au client + un SMS par vendeur
        $this->assertCount(3, $this->sent);
        $this->assertStringContainsString('24 000 XOF', $this->sent[0]['message']);
    }

    public function test_seller_is_warned_once_when_stock_runs_low_then_out(): void
    {
        $variant = $this->variant(5000, 4);
        $variant->update(['attributes' => ['color' => 'Preto']]);
        $shopPhone = $variant->product->shop->phone;
        $sellerMessages = fn () => collect($this->sent)->where('phone', $shopPhone)->pluck('message')->values();

        // 4 → 3 : au-dessus du seuil (2), pas d'alerte
        $this->postJson('/api/v1/cart/items', ['variant_id' => $variant->id, 'quantity' => 1]);
        $this->checkout()->assertCreated();
        $this->assertCount(1, $sellerMessages()); // seulement « nouvelle commande »

        // 3 → 2 : passage du seuil
        $this->postJson('/api/v1/cart/items', ['variant_id' => $variant->id, 'quantity' => 1]);
        $this->checkout()->assertCreated();
        $this->assertCount(3, $sellerMessages());
        $this->assertStringContainsString('stock baixo para '.$variant->product->name.' (Preto), restam 2', $sellerMessages()[2]);

        // 2 → 1 : déjà prévenu, pas de nouvelle alerte
        $this->postJson('/api/v1/cart/items', ['variant_id' => $variant->id, 'quantity' => 1]);
        $this->checkout()->assertCreated();
        $this->assertCount(4, $sellerMessages());

        // 1 → 0 : rupture
        $this->postJson('/api/v1/cart/items', ['variant_id' => $variant->id, 'quantity' => 1]);
        $this->checkout()->assertCreated();
        $this->assertCount(6, $sellerMessages());
        $this->assertStringContainsString('esgotou', $sellerMessages()[5]);
    }

    public function test_low_stock_threshold_crossing(): void
    {
        $this->assertFalse(CheckoutService::crossesLowStock(10, 5));
        $this->assertTrue(CheckoutService::crossesLowStock(5, 2));
        $this->assertFalse(CheckoutService::crossesLowStock(2, 1));
        $this->assertTrue(CheckoutService::crossesLowStock(1, 0));
        config(['kumpra.orders.low_stock_threshold' => -1]);
        $this->assertFalse(CheckoutService::crossesLowStock(5, 1));
        $this->assertTrue(CheckoutService::crossesLowStock(1, 0));
    }

    public function test_order_items_give_product_slug_to_order_again(): void
    {
        $variant = $this->variant(5000, 5);
        $this->postJson('/api/v1/cart/items', ['variant_id' => $variant->id, 'quantity' => 1]);
        $reference = $this->checkout()->assertCreated()->json('data.reference');

        $this->getJson('/api/v1/orders/'.$reference)
            ->assertJsonPath('data.shops.0.items.0.variant_id', $variant->id)
            ->assertJsonPath('data.shops.0.items.0.product_slug', $variant->product->slug);

        // produit retiré depuis : pas de lien, la commande reste lisible
        $variant->product->delete();
        $this->getJson('/api/v1/orders/'.$reference)->assertOk()->assertJsonPath('data.shops.0.items.0.product_slug', null);
    }

    public function test_same_idempotency_key_does_not_create_a_second_order(): void
    {
        $this->postJson('/api/v1/cart/items', ['variant_id' => $this->variant()->id]);

        $first = $this->checkout(headers: ['Idempotency-Key' => 'abc-123'])->assertCreated()->json('data.reference');
        $this->checkout(headers: ['Idempotency-Key' => 'abc-123'])->assertOk()->assertJsonPath('data.reference', $first);

        $this->assertSame(1, Order::count());
    }

    public function test_checkout_fails_when_stock_dropped_since_adding_to_cart(): void
    {
        $variant = $this->variant(stock: 3);
        $this->postJson('/api/v1/cart/items', ['variant_id' => $variant->id, 'quantity' => 3]);
        $variant->update(['stock' => 1]); // un autre client a acheté entre-temps

        $this->getJson('/api/v1/cart')->assertJsonPath('data.has_problems', true)
            ->assertJsonPath('data.shops.0.items.0.problem', 'insufficient_stock');
        $this->checkout()->assertJsonValidationErrors('cart');
        $this->assertSame(0, Order::count());
        $this->assertSame(1, $variant->fresh()->stock);
    }

    public function test_empty_cart_and_outside_zone_are_refused(): void
    {
        $this->checkout()->assertJsonValidationErrors('cart');

        $this->postJson('/api/v1/cart/items', ['variant_id' => $this->variant()->id]);
        $far = Address::factory()->for($this->customer)->create(['latitude' => 12.28, 'longitude' => -14.22]);
        $this->checkout(['address_id' => $far->id])->assertJsonValidationErrors('address_id');
    }

    public function test_cannot_use_someone_elses_address_or_unsupported_payment(): void
    {
        $other = Address::factory()->create();
        $this->checkout(['address_id' => $other->id, 'payment_method' => 'telecel_money'])
            ->assertJsonValidationErrors(['address_id', 'payment_method']);
    }

    public function test_customer_cancels_pending_order_and_stock_is_restored(): void
    {
        $variant = $this->variant(stock: 5);
        $this->postJson('/api/v1/cart/items', ['variant_id' => $variant->id, 'quantity' => 2]);
        $reference = $this->checkout()->json('data.reference');

        $this->postJson("/api/v1/orders/{$reference}/cancel", ['reason' => 'Mudei de ideias'])
            ->assertOk()
            ->assertJsonPath('data.status', 'cancelled');
        $this->assertSame(5, $variant->fresh()->stock);

        Order::first()->update(['status' => OrderStatus::OutForDelivery]);
        $this->postJson("/api/v1/orders/{$reference}/cancel")->assertJsonValidationErrors('status');
    }

    public function test_customer_sees_only_own_orders(): void
    {
        $this->postJson('/api/v1/cart/items', ['variant_id' => $this->variant()->id]);
        $reference = $this->checkout()->json('data.reference');
        $this->getJson('/api/v1/orders')->assertJsonCount(1, 'data');

        Sanctum::actingAs(User::factory()->create());
        $this->getJson("/api/v1/orders/{$reference}")->assertNotFound();
    }

    public function test_seller_sees_only_own_items_with_commission(): void
    {
        $shop = Shop::factory()->verified()->create();
        $mine = $this->variant(10000, shop: $shop);
        $this->postJson('/api/v1/cart/items', ['variant_id' => $mine->id]);
        $this->postJson('/api/v1/cart/items', ['variant_id' => $this->variant(2500)->id]);
        $this->checkout()->assertCreated();

        Sanctum::actingAs($shop->owner);
        $this->getJson('/api/v1/seller/orders')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonCount(1, 'data.0.items')
            ->assertJsonPath('data.0.shop_total', 10000)
            ->assertJsonPath('data.0.commission', 1000)
            ->assertJsonPath('data.0.net', 9000);
    }
}
