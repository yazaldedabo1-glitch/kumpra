<?php

namespace Tests\Feature;

use App\Contracts\SmsSender;
use App\Models\Address;
use App\Models\Delivery;
use App\Models\Order;
use App\Models\Product;
use App\Models\ProductVariant;
use App\Models\Shop;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class DeliveryFlowTest extends TestCase
{
    use RefreshDatabase;

    private array $sent = [];

    private User $customer;

    private User $admin;

    private User $courier;

    /** @var array<int, Shop> */
    private array $shops;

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

        $this->customer = User::factory()->create(['locale' => 'fr']);
        $this->admin = User::factory()->admin()->create();
        $this->courier = User::factory()->courier()->create(['name' => 'Braima']);
        $this->shops = [Shop::factory()->verified()->create(), Shop::factory()->verified()->create()];
    }

    /** Commande de deux boutiques : 10 000 + 2 500, livraison 1 500, total 14 000 XOF. */
    private function placeOrder(): Order
    {
        $address = Address::factory()->for($this->customer)->create(['latitude' => 11.86, 'longitude' => -15.6]);
        Sanctum::actingAs($this->customer);

        foreach ([[$this->shops[0], 10000], [$this->shops[1], 2500]] as [$shop, $price]) {
            $variant = ProductVariant::factory()->for(Product::factory()->for($shop))->create(['price' => $price, 'stock' => 5]);
            $this->postJson('/api/v1/cart/items', ['variant_id' => $variant->id])->assertOk();
        }

        $this->postJson('/api/v1/orders', ['address_id' => $address->id, 'payment_method' => 'cash_on_delivery'])->assertCreated();
        $this->sent = [];

        return Order::latest('id')->first();
    }

    private function confirmBySellers(Order $order): void
    {
        foreach ($this->shops as $shop) {
            Sanctum::actingAs($shop->owner);
            $this->postJson("/api/v1/seller/orders/{$order->reference}/ready")->assertOk();
        }
    }

    private function assign(Order $order): int
    {
        Sanctum::actingAs($this->admin);

        return $this->postJson("/api/v1/admin/orders/{$order->reference}/assign", ['courier_id' => $this->courier->id])
            ->assertOk()
            ->json('data.id');
    }

    public function test_full_cash_on_delivery_flow(): void
    {
        $order = $this->placeOrder();

        // 1. les vendeurs acceptent : la commande n'est confirmée qu'après le dernier
        Sanctum::actingAs($this->shops[0]->owner);
        $this->postJson("/api/v1/seller/orders/{$order->reference}/confirm")->assertOk()->assertJsonPath('status', 'pending');
        Sanctum::actingAs($this->shops[1]->owner);
        $this->postJson("/api/v1/seller/orders/{$order->reference}/confirm")->assertOk()->assertJsonPath('status', 'confirmed');
        $this->assertStringContainsString('est confirmée', $this->sent[0]['message']);

        // 2. l'admin affecte un livreur
        $deliveryId = $this->assign($order);
        $this->assertSame('preparing', $order->fresh()->status->value);

        // 3. le livreur voit sa course avec le GPS, le repère, les boutiques et le cash à encaisser
        Sanctum::actingAs($this->courier);
        $this->getJson('/api/v1/courier/deliveries')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.cash_to_collect', 14000)
            ->assertJsonPath('data.0.destination.landmark', $order->delivery_landmark)
            ->assertJsonCount(2, 'data.0.pickups');
        $this->assertStringContainsString('google.com/maps', $this->getJson("/api/v1/courier/deliveries/{$deliveryId}")->json('data.destination.maps_url'));

        // 4. récupération puis livraison
        $this->postJson("/api/v1/courier/deliveries/{$deliveryId}/pickup")->assertOk()->assertJsonPath('data.order_status', 'out_for_delivery');
        $this->assertStringContainsString('Braima', end($this->sent)['message']);
        $this->postJson("/api/v1/courier/deliveries/{$deliveryId}/deliver", ['cash_collected' => 14000])
            ->assertOk()
            ->assertJsonPath('data.status', 'delivered')
            ->assertJsonPath('data.order_status', 'delivered');

        $order->refresh();
        $this->assertSame('paid', $order->payments->first()->status->value);
        $this->assertTrue($order->items->every(fn ($item) => $item->status->value === 'delivered'));
        $this->getJson('/api/v1/courier/cash')->assertJson(['cash_in_hand' => 14000, 'deliveries' => 1]);

        // 5. l'admin récupère le cash du livreur
        Sanctum::actingAs($this->admin);
        $this->getJson('/api/v1/admin/couriers')->assertJsonPath('0.cash_in_hand', 14000);
        $this->getJson('/api/v1/admin/deliveries/pending-cash')->assertJsonCount(1, 'data');
        $this->postJson("/api/v1/admin/deliveries/{$deliveryId}/reconcile")->assertOk();
        $this->postJson("/api/v1/admin/deliveries/{$deliveryId}/reconcile")->assertUnprocessable();
        $this->getJson('/api/v1/admin/couriers')->assertJsonPath('0.cash_in_hand', 0);
    }

    public function test_customer_sees_courier_only_while_delivery_is_in_progress(): void
    {
        $order = $this->placeOrder();
        $this->confirmBySellers($order);
        $deliveryId = $this->assign($order);

        Sanctum::actingAs($this->customer);
        $this->getJson("/api/v1/orders/{$order->reference}")
            ->assertOk()
            ->assertJsonPath('data.delivery.status', 'assigned')
            ->assertJsonPath('data.delivery.courier.name', 'Braima')
            ->assertJsonPath('data.delivery.courier.phone', $this->courier->phone);

        Sanctum::actingAs($this->courier);
        $this->postJson("/api/v1/courier/deliveries/{$deliveryId}/pickup")->assertOk();
        $this->postJson("/api/v1/courier/deliveries/{$deliveryId}/deliver", ['cash_collected' => 14000])->assertOk();

        // Livrée : le numéro du livreur n'est plus communiqué.
        Sanctum::actingAs($this->customer);
        $response = $this->getJson("/api/v1/orders/{$order->reference}")->assertOk()->assertJsonPath('data.status', 'delivered');
        $this->assertNull($response->json('data.delivery.courier'));
        $this->assertNotNull($response->json('data.delivery.picked_up_at'));
    }

    public function test_delivery_code_proves_the_handover(): void
    {
        $order = $this->placeOrder();
        $this->confirmBySellers($order);
        $deliveryId = $this->assign($order);

        // le client voit son code ; le livreur et le vendeur, jamais
        Sanctum::actingAs($this->customer);
        $code = $this->getJson("/api/v1/orders/{$order->reference}")->json('data.delivery.code');
        $this->assertMatchesRegularExpression('/^\d{4}$/', $code);

        Sanctum::actingAs($this->courier);
        $course = $this->getJson("/api/v1/courier/deliveries/{$deliveryId}")->assertOk();
        $this->assertStringNotContainsString('"'.$code.'"', $course->getContent());
        $this->assertArrayNotHasKey('delivery_code', $course->json('data'));
        Sanctum::actingAs($this->shops[0]->owner);
        $this->assertStringNotContainsString('delivery_code', $this->getJson('/api/v1/seller/orders')->getContent());

        // « en route » : le code part par SMS
        Sanctum::actingAs($this->courier);
        $this->postJson("/api/v1/courier/deliveries/{$deliveryId}/pickup")->assertOk();
        $this->assertStringContainsString($code, end($this->sent)['message']);

        // code juste (espaces tolérés) : remise confirmée, visible par l'admin
        $this->postJson("/api/v1/courier/deliveries/{$deliveryId}/deliver", ['cash_collected' => 14000, 'delivery_code' => substr($code, 0, 2).' '.substr($code, 2)])
            ->assertOk()
            ->assertJsonPath('data.code_confirmed', true);
        Sanctum::actingAs($this->admin);
        $this->getJson('/api/v1/admin/deliveries/pending-cash')->assertJsonPath('data.0.code_confirmed', true);

        // livrée : le code n'est plus montré au client
        Sanctum::actingAs($this->customer);
        $this->assertNull($this->getJson("/api/v1/orders/{$order->reference}")->json('data.delivery.code'));
    }

    public function test_wrong_or_missing_code_does_not_block_the_delivery_but_is_flagged(): void
    {
        foreach ([['0000x', false], [null, null]] as [$typed, $expected]) {
            $order = $this->placeOrder();
            $this->confirmBySellers($order);
            $deliveryId = $this->assign($order);
            $delivery = $order->deliveries()->first();
            $delivery->update(['delivery_code' => '1234']);

            Sanctum::actingAs($this->courier);
            $this->postJson("/api/v1/courier/deliveries/{$deliveryId}/pickup")->assertOk();
            $this->postJson("/api/v1/courier/deliveries/{$deliveryId}/deliver", array_filter(['cash_collected' => 14000, 'delivery_code' => $typed], fn ($v) => $v !== null))
                ->assertOk()
                ->assertJsonPath('data.status', 'delivered')
                ->assertJsonPath('data.code_confirmed', $expected);
        }
    }

    public function test_offline_actions_keep_the_time_they_happened(): void
    {
        $this->travelTo(now()->setTime(9, 0));
        $order = $this->placeOrder();
        $this->confirmBySellers($order);
        $deliveryId = $this->assign($order);

        // Le livreur récupère à 10 h et livre à 10 h 40 sans réseau ; l'app envoie tout à 12 h.
        $this->travelTo(now()->setTime(12, 0));
        Sanctum::actingAs($this->courier);
        $this->postJson("/api/v1/courier/deliveries/{$deliveryId}/pickup", ['occurred_at' => now()->setTime(10, 0)->toIso8601String()])->assertOk();
        $this->postJson("/api/v1/courier/deliveries/{$deliveryId}/deliver", [
            'cash_collected' => 14000,
            'occurred_at' => now()->setTime(10, 40)->toIso8601String(),
        ])->assertOk()->assertJsonPath('data.status', 'delivered');

        $delivery = Delivery::find($deliveryId);
        $this->assertSame('10:00', $delivery->picked_up_at->format('H:i'));
        $this->assertSame('10:40', $delivery->delivered_at->format('H:i'));
        $this->assertSame('10:40', $order->fresh()->payments->first()->paid_at->format('H:i'));

        // Une heure dans le futur ou avant l'affectation est ramenée à une valeur possible.
        $order2 = $this->placeOrder();
        $this->confirmBySellers($order2);
        $id2 = $this->assign($order2);
        Sanctum::actingAs($this->courier);
        $this->postJson("/api/v1/courier/deliveries/{$id2}/pickup", ['occurred_at' => now()->subDays(3)->toIso8601String()])->assertOk();
        $this->postJson("/api/v1/courier/deliveries/{$id2}/deliver", ['cash_collected' => 14000, 'occurred_at' => now()->addHour()->toIso8601String()])->assertOk();
        $d2 = Delivery::find($id2);
        $this->assertTrue($d2->picked_up_at->equalTo($d2->assigned_at));
        $this->assertSame('12:00', $d2->delivered_at->format('H:i'));

        $this->postJson("/api/v1/courier/deliveries/{$id2}/deliver", ['cash_collected' => 1, 'occurred_at' => 'hier'])->assertUnprocessable();
    }

    public function test_cannot_assign_before_all_sellers_confirm_or_to_non_courier(): void
    {
        $order = $this->placeOrder();
        Sanctum::actingAs($this->admin);

        $this->postJson("/api/v1/admin/orders/{$order->reference}/assign", ['courier_id' => $this->courier->id])
            ->assertJsonValidationErrors('status');

        $this->confirmBySellers($order);
        Sanctum::actingAs($this->admin);
        $this->postJson("/api/v1/admin/orders/{$order->reference}/assign", ['courier_id' => $this->customer->id])
            ->assertJsonValidationErrors('courier_id');
    }

    public function test_failed_delivery_goes_back_to_admin_for_a_new_attempt(): void
    {
        $order = $this->placeOrder();
        $this->confirmBySellers($order);
        $first = $this->assign($order);

        Sanctum::actingAs($this->courier);
        $this->postJson("/api/v1/courier/deliveries/{$first}/pickup")->assertOk();
        $this->postJson("/api/v1/courier/deliveries/{$first}/fail", ['reason' => 'Cliente ausente'])
            ->assertOk()
            ->assertJsonPath('data.status', 'failed')
            ->assertJsonPath('data.order_status', 'confirmed');
        $this->assertStringContainsString("n'avons pas pu livrer", end($this->sent)['message']);

        $second = $this->assign($order);
        $this->assertNotSame($first, $second);
        $this->assertSame(14000, Delivery::find($second)->cash_to_collect);
    }

    public function test_courier_only_sees_own_deliveries_and_customers_cannot_use_courier_api(): void
    {
        $order = $this->placeOrder();
        $this->confirmBySellers($order);
        $id = $this->assign($order);

        Sanctum::actingAs(User::factory()->courier()->create());
        $this->getJson("/api/v1/courier/deliveries/{$id}")->assertNotFound();

        Sanctum::actingAs($this->customer);
        $this->getJson('/api/v1/courier/deliveries')->assertForbidden();
    }

    public function test_seller_cannot_act_on_orders_without_their_items(): void
    {
        $order = $this->placeOrder();
        Sanctum::actingAs(Shop::factory()->verified()->create()->owner);

        $this->postJson("/api/v1/seller/orders/{$order->reference}/confirm")->assertNotFound();
    }

    public function test_admin_can_cancel_an_order_in_preparation(): void
    {
        $order = $this->placeOrder();
        $this->confirmBySellers($order);
        $this->assign($order);

        Sanctum::actingAs($this->customer);
        $this->postJson("/api/v1/orders/{$order->reference}/cancel")->assertJsonValidationErrors('status');

        Sanctum::actingAs($this->admin);
        $this->sent = [];
        $this->postJson("/api/v1/admin/orders/{$order->reference}/cancel", ['reason' => 'Rupture chez le vendeur'])
            ->assertOk()
            ->assertJsonPath('data.status', 'cancelled');
        $this->assertSame(5, $order->items->first()->variant->fresh()->stock);

        // client et les deux vendeurs prévenus
        $this->assertSame([$this->customer->phone, $this->shops[0]->phone, $this->shops[1]->phone], array_column($this->sent, 'phone'));
        $this->assertStringContainsString('annulée', $this->sent[0]['message']);
        $this->assertStringContainsString($order->reference, $this->sent[1]['message']);
    }

    public function test_admin_creates_a_courier(): void
    {
        Sanctum::actingAs($this->admin);

        $this->postJson('/api/v1/admin/couriers', ['phone' => '955 44 33 22', 'name' => 'Sana'])
            ->assertCreated()
            ->assertJsonPath('data.role', 'courier')
            ->assertJsonPath('data.phone', '+245955443322');
    }

    public function test_order_after_cutoff_is_delivered_next_morning_from_opening(): void
    {
        Sanctum::actingAs($this->admin);
        $zone = $this->getJson('/api/v1/admin/delivery-zones')->assertOk()->collect('data')->firstWhere('neighborhood', 'Bandim');
        $this->patchJson("/api/v1/admin/delivery-zones/{$zone['id']}", ['min_minutes' => 40, 'max_minutes' => 90])->assertOk();

        // 15:59 : encore livrée le jour même
        $this->travelTo(now()->setDate(2026, 12, 16)->setTime(15, 59));
        $order = $this->placeOrderAt('Bandim');
        $this->assertSame('2026-12-16 16:39', $order->eta_from->format('Y-m-d H:i'));
        $this->assertSame('2026-12-16 17:29', $order->eta_to->format('Y-m-d H:i'));

        // 16:00 et le soir : le lendemain entre 8:00 et 9:30
        foreach ([[16, 0], [19, 55], [23, 59]] as [$h, $m]) {
            $this->travelTo(now()->setDate(2026, 12, 16)->setTime($h, $m));
            $order = $this->placeOrderAt('Bandim');
            $this->assertSame('2026-12-17 08:00', $order->eta_from->format('Y-m-d H:i'));
            $this->assertSame('2026-12-17 09:30', $order->eta_to->format('Y-m-d H:i'));
        }

        // dans la nuit, avant l'ouverture : le matin même dès 8:00
        $this->travelTo(now()->setDate(2026, 12, 17)->setTime(3, 0));
        $order = $this->placeOrderAt('Bandim');
        $this->assertSame('2026-12-17 08:00', $order->eta_from->format('Y-m-d H:i'));
        $this->assertSame('2026-12-17 09:30', $order->eta_to->format('Y-m-d H:i'));
    }

    public function test_delivery_estimate_by_neighborhood_then_by_ride_after_pickup(): void
    {
        $this->travelTo(now()->setTime(10, 0));
        // quartiers et délais publics (pour la fiche produit et le choix de l'adresse)
        $this->getJson('/api/v1/delivery-zones')->assertOk()
            ->assertJsonPath('data.0.neighborhood', 'Bissau Velho')
            ->assertJsonPath('default.max_minutes', 180);

        // l'admin règle Bandim : 40 à 90 min, trajet 20 min
        Sanctum::actingAs($this->admin);
        $zone = $this->getJson('/api/v1/admin/delivery-zones')->assertOk()->collect('data')->firstWhere('neighborhood', 'Bandim');
        $this->patchJson("/api/v1/admin/delivery-zones/{$zone['id']}", ['min_minutes' => 40, 'max_minutes' => 90, 'ride_minutes' => 20])->assertOk();
        $this->patchJson("/api/v1/admin/delivery-zones/{$zone['id']}", ['min_minutes' => 100, 'max_minutes' => 90])->assertUnprocessable();
        $this->postJson('/api/v1/admin/delivery-zones', ['neighborhood' => 'Bandim', 'min_minutes' => 30, 'max_minutes' => 60])->assertUnprocessable();
        $this->postJson('/api/v1/admin/delivery-zones', ['neighborhood' => 'Safim', 'min_minutes' => 120, 'max_minutes' => 240])->assertCreated();
        Sanctum::actingAs($this->customer);
        $this->getJson('/api/v1/delivery-zones')->assertOk()->assertJsonCount(11, 'data');

        // commande pour Bandim : arrivée entre 10:40 et 11:30
        Address::factory()->for($this->customer)->create(['neighborhood' => 'Bandim', 'latitude' => 11.86, 'longitude' => -15.6]);
        $order = $this->placeOrderAt('Bandim');
        $this->assertSame('10:40', $order->eta_from->format('H:i'));
        $this->assertSame('11:30', $order->eta_to->format('H:i'));
        Sanctum::actingAs($this->customer);
        $this->getJson("/api/v1/orders/{$order->reference}")->assertJsonPath('data.eta.to', $order->eta_to->toJSON());

        // l'équipe annonce un retard : 60 à 120 min à partir de maintenant
        $this->travelTo(now()->setTime(10, 30));
        Sanctum::actingAs($this->admin);
        $this->postJson("/api/v1/admin/orders/{$order->reference}/eta", ['min_minutes' => 60, 'max_minutes' => 120])->assertOk();
        $this->assertSame('12:30', $order->fresh()->eta_to->format('H:i'));

        // colis récupéré à 11:00 : le livreur arrive entre 11:10 et 11:35 (trajet 20 min)
        $this->confirmBySellers($order);
        $deliveryId = $this->assign($order);
        $this->travelTo(now()->setTime(11, 0));
        Sanctum::actingAs($this->courier);
        $this->postJson("/api/v1/courier/deliveries/{$deliveryId}/pickup")->assertOk();
        $this->assertSame('11:10', $order->fresh()->eta_from->format('H:i'));
        $this->assertSame('11:35', $order->fresh()->eta_to->format('H:i'));

        // livrée : plus d'estimation affichée
        $this->postJson("/api/v1/courier/deliveries/{$deliveryId}/deliver", ['cash_collected' => $order->total])->assertOk();
        Sanctum::actingAs($this->customer);
        $this->getJson("/api/v1/orders/{$order->reference}")->assertJsonMissingPath('data.eta');
        Sanctum::actingAs($this->admin);
        $this->postJson("/api/v1/admin/orders/{$order->reference}/eta", ['min_minutes' => 10, 'max_minutes' => 20])->assertStatus(422);
    }

    private function placeOrderAt(string $neighborhood): Order
    {
        $address = Address::factory()->for($this->customer)->create(['neighborhood' => $neighborhood, 'latitude' => 11.86, 'longitude' => -15.6]);
        Sanctum::actingAs($this->customer);
        $variant = ProductVariant::factory()->for(Product::factory()->for($this->shops[0]))->create(['price' => 5000, 'stock' => 5]);
        $this->postJson('/api/v1/cart/items', ['variant_id' => $variant->id])->assertOk();
        $variant = ProductVariant::factory()->for(Product::factory()->for($this->shops[1]))->create(['price' => 5000, 'stock' => 5]);
        $this->postJson('/api/v1/cart/items', ['variant_id' => $variant->id])->assertOk();
        $this->postJson('/api/v1/orders', ['address_id' => $address->id, 'payment_method' => 'cash_on_delivery'])->assertCreated();

        return Order::latest('id')->first();
    }
}
