<?php

namespace Tests\Feature;

use App\Enums\DeliveryStatus;
use App\Enums\OrderStatus;
use App\Enums\ReviewStatus;
use App\Enums\ShopStatus;
use App\Models\Delivery;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Product;
use App\Models\Review;
use App\Models\Shop;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AdminDashboardTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Carbon::setTestNow('2026-12-06 15:00:00');
    }

    protected function tearDown(): void
    {
        Carbon::setTestNow();
        parent::tearDown();
    }

    private function order(OrderStatus $status, string $at, int $subtotal = 10000, int $commission = 1000): Order
    {
        $order = Order::factory()->create(['status' => $status, 'subtotal' => $subtotal, 'delivery_fee' => 1000, 'total' => $subtotal + 1000]);
        $order->forceFill(['created_at' => $at, 'updated_at' => $at])->saveQuietly();
        $shop = Shop::factory()->create();
        OrderItem::create([
            'order_id' => $order->id, 'shop_id' => $shop->id, 'product_name' => 'Produto', 'unit_price' => $subtotal,
            'quantity' => 1, 'line_total' => $subtotal, 'commission_amount' => $commission,
            'status' => $status === OrderStatus::Cancelled ? 'cancelled' : 'confirmed',
        ]);

        return $order;
    }

    public function test_admin_sees_the_day_figures_waiting_work_and_late_orders(): void
    {
        // aujourd'hui : 2 commandes gardées, 1 annulée
        $this->order(OrderStatus::Pending, '2026-12-06 09:00:00', 10000, 1000); // vendeur en retard (6 h)
        $confirmed = $this->order(OrderStatus::Confirmed, '2026-12-06 14:30:00', 20000, 2000); // à affecter, pas encore en retard
        $this->order(OrderStatus::Cancelled, '2026-12-06 10:00:00', 50000, 5000);
        // hier : livrée aujourd'hui, cash pas encore remis
        $old = $this->order(OrderStatus::Delivered, '2026-12-05 18:00:00', 8000, 800);
        Delivery::create(['order_id' => $old->id, 'status' => DeliveryStatus::Delivered, 'cash_to_collect' => 9000,
            'cash_collected' => 9000, 'delivered_at' => '2026-12-06 08:00:00']);
        // colis récupéré il y a 4 h
        $out = $this->order(OrderStatus::OutForDelivery, '2026-12-04 10:00:00');
        Delivery::create(['order_id' => $out->id, 'status' => DeliveryStatus::PickedUp, 'cash_to_collect' => 11000, 'picked_up_at' => '2026-12-06 11:00:00']);

        Shop::factory()->create(['status' => ShopStatus::Pending]);
        Review::create(['user_id' => User::factory()->create()->id, 'product_id' => Product::factory()->create()->id,
            'order_item_id' => $confirmed->items()->first()->id, 'rating' => 1, 'status' => ReviewStatus::Published]);

        Sanctum::actingAs(User::factory()->admin()->create());
        $data = $this->getJson('/api/v1/admin/dashboard')->assertOk()->json('data');

        $this->assertSame('2026-12-06', $data['date']);
        $this->assertSame(['orders' => 3, 'cancelled' => 1, 'sales' => 30000, 'delivery_fees' => 2000, 'commission' => 3000,
            'delivered' => 1, 'failed' => 0, 'cash_collected' => 9000], $data['today']);
        $this->assertSame(1, $data['now']['waiting_seller']);
        $this->assertSame(1, $data['now']['to_assign']);
        $this->assertSame(1, $data['now']['on_the_way']);
        $this->assertSame(9000, $data['now']['cash_in_hand']);
        $this->assertGreaterThanOrEqual(1, $data['now']['pending_shops']);
        $this->assertSame(1, $data['now']['low_reviews']);

        // le plus en retard d'abord : vendeur (360 min) puis livraison (240 min)
        $this->assertSame(['seller', 'delivery'], array_column($data['late'], 'reason'));
        $this->assertSame([360, 240], array_column($data['late'], 'minutes'));

        $this->assertCount(7, $data['week']);
        $this->assertSame(['date' => '2026-12-06', 'orders' => 2, 'sales' => 30000], $data['week'][6]);
        $this->assertSame(['date' => '2026-12-05', 'orders' => 1, 'sales' => 8000], $data['week'][5]);
    }

    public function test_an_earlier_day_can_be_shown(): void
    {
        $this->order(OrderStatus::Delivered, '2026-12-05 18:00:00', 8000, 800);
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->getJson('/api/v1/admin/dashboard?date=2026-12-05')->assertOk()
            ->assertJsonPath('data.date', '2026-12-05')
            ->assertJsonPath('data.today.orders', 1)
            ->assertJsonPath('data.today.commission', 800);
        $this->getJson('/api/v1/admin/dashboard?date=hier')->assertUnprocessable();
    }

    public function test_only_admins_see_the_dashboard(): void
    {
        Sanctum::actingAs(User::factory()->create());
        $this->getJson('/api/v1/admin/dashboard')->assertForbidden();
    }

    public function test_admin_filters_figures_by_date_range(): void
    {
        $this->order(OrderStatus::Confirmed, '2026-11-30 10:00:00', 5000, 500); // avant la période
        $this->order(OrderStatus::Confirmed, '2026-12-01 10:00:00', 10000, 1000);
        $this->order(OrderStatus::Delivered, '2026-12-03 10:00:00', 20000, 2000);
        $this->order(OrderStatus::Cancelled, '2026-12-04 10:00:00', 7000, 700);
        $this->order(OrderStatus::Confirmed, '2026-12-06 10:00:00', 40000, 4000); // après la période

        Sanctum::actingAs(User::factory()->admin()->create());
        $data = $this->getJson('/api/v1/admin/dashboard?from=2026-12-01&to=2026-12-05')->assertOk()->json('data');

        $this->assertSame(['2026-12-01', '2026-12-05', '2026-12-05'], [$data['from'], $data['to'], $data['date']]);
        $this->assertSame(3, $data['today']['orders']);
        $this->assertSame(1, $data['today']['cancelled']);
        $this->assertSame(30000, $data['today']['sales']);
        $this->assertSame(3000, $data['today']['commission']);
        // graphique : un point par jour de la période
        $this->assertSame('day', $data['series_unit']);
        $this->assertSame(['2026-12-01', '2026-12-02', '2026-12-03', '2026-12-04', '2026-12-05'], array_column($data['week'], 'date'));
        $this->assertSame([10000, 0, 20000, 0, 0], array_column($data['week'], 'sales'));

        // longue période : un point par mois
        $year = $this->getJson('/api/v1/admin/dashboard?from=2026-01-01&to=2026-12-31')->assertOk()->json('data');
        $this->assertSame('month', $year['series_unit']);
        $this->assertCount(12, $year['week']);
        $this->assertSame(['date' => '2026-12', 'orders' => 3, 'sales' => 70000], $year['week'][11]);

        $this->getJson('/api/v1/admin/dashboard?from=2026-12-05&to=2026-12-01')->assertUnprocessable();
        $this->getJson('/api/v1/admin/dashboard?from=2025-01-01&to=2026-12-31')->assertUnprocessable()->assertJsonPath('errors.to.0', 'O período não pode passar de um ano.');
        $this->getJson('/api/v1/admin/dashboard?from=2026-12-01')->assertUnprocessable();
    }
}
