<?php

namespace Tests\Feature;

use App\Enums\DeliveryStatus;
use App\Models\Delivery;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Shop;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AdminCouriersTest extends TestCase
{
    use RefreshDatabase;

    private User $courier;

    protected function setUp(): void
    {
        parent::setUp();
        Carbon::setTestNow('2026-12-10 12:00:00');
        $this->courier = User::factory()->create(['role' => 'courier', 'name' => 'Braima']);
        $shop = Shop::factory()->verified()->create(['name' => 'Loja Djassi']);

        $delivery = function (string $zone, DeliveryStatus $status, array $extra = []) use ($shop) {
            $order = Order::factory()->create(['delivery_neighborhood' => $zone, 'total' => 11000]);
            OrderItem::create(['order_id' => $order->id, 'shop_id' => $shop->id, 'product_name' => 'Produto', 'unit_price' => 10000,
                'quantity' => 1, 'line_total' => 10000, 'status' => 'confirmed']);

            return Delivery::create(['order_id' => $order->id, 'courier_id' => $this->courier->id, 'status' => $status,
                'cash_to_collect' => 11000, 'assigned_at' => now()->subHour(), ...$extra]);
        };
        $delivery('Bairro Militar', DeliveryStatus::Assigned);
        $delivery('Bairro Militar', DeliveryStatus::PickedUp, ['picked_up_at' => now()]);
        $delivery('Missirá', DeliveryStatus::Assigned);
        $delivery('Pluba', DeliveryStatus::Delivered, ['cash_collected' => 11000, 'assigned_at' => now()->subMinutes(90), 'delivered_at' => now()->subMinutes(30)]);
        $delivery('Pluba', DeliveryStatus::Failed, ['failure_reason' => 'Cliente ausente']);

        Sanctum::actingAs(User::factory()->admin()->create());
    }

    protected function tearDown(): void
    {
        Carbon::setTestNow();
        parent::tearDown();
    }

    public function test_courier_sees_today_summary_and_cash_to_hand_back(): void
    {
        // une livraison d'hier, pas encore remise : comptée dans le cash à rendre, pas dans le bilan du jour
        $order = Order::factory()->create();
        Delivery::create(['order_id' => $order->id, 'courier_id' => $this->courier->id, 'status' => DeliveryStatus::Delivered,
            'cash_to_collect' => 5000, 'cash_collected' => 5000, 'assigned_at' => now()->subDay(), 'delivered_at' => now()->subDay()]);

        Sanctum::actingAs($this->courier);
        $this->getJson('/api/v1/courier/cash')
            ->assertOk()
            ->assertJson(['cash_in_hand' => 16000, 'deliveries' => 2, 'today' => ['delivered' => 1, 'failed' => 1, 'cash_collected' => 11000]]);
    }

    public function test_courier_list_shows_load_zones_and_cash(): void
    {
        $this->getJson('/api/v1/admin/couriers')
            ->assertOk()
            ->assertJsonPath('0.name', 'Braima')
            ->assertJsonPath('0.active_deliveries', 3)
            ->assertJsonPath('0.zones', ['Bairro Militar', 'Missirá'])
            ->assertJsonPath('0.to_collect', 33000)
            ->assertJsonPath('0.delivered_today', 1)
            ->assertJsonPath('0.cash_in_hand', 11000);
    }

    public function test_courier_detail_has_stats_active_runs_and_history(): void
    {
        $this->getJson("/api/v1/admin/couriers/{$this->courier->id}")
            ->assertOk()
            ->assertJsonPath('data.stats.active', 3)
            ->assertJsonPath('data.stats.delivered_total', 1)
            ->assertJsonPath('data.stats.failed_total', 1)
            ->assertJsonPath('data.stats.avg_minutes', 60)
            ->assertJsonPath('data.zones.0', ['neighborhood' => 'Bairro Militar', 'count' => 2])
            ->assertJsonCount(3, 'data.active')
            ->assertJsonPath('data.active.0.shops', ['Loja Djassi'])
            ->assertJsonCount(2, 'data.history')
            ->assertJsonFragment(['failure_reason' => 'Cliente ausente']);
    }

    public function test_detail_is_only_for_couriers_and_admins(): void
    {
        $this->getJson('/api/v1/admin/couriers/'.User::factory()->create()->id)->assertNotFound();
        Sanctum::actingAs($this->courier);
        $this->getJson("/api/v1/admin/couriers/{$this->courier->id}")->assertForbidden();
    }
}
