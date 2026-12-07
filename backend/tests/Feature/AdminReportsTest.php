<?php

namespace Tests\Feature;

use App\Enums\DeliveryStatus;
use App\Enums\OrderStatus;
use App\Models\Delivery;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Payout;
use App\Models\Shop;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AdminReportsTest extends TestCase
{
    use RefreshDatabase;

    private Shop $shopA;

    private Shop $shopB;

    private User $courier;

    protected function setUp(): void
    {
        parent::setUp();
        $this->shopA = Shop::factory()->verified()->create(['name' => 'Loja A']);
        $this->shopB = Shop::factory()->verified()->create(['name' => 'Loja B']);
        $this->courier = User::factory()->create(['name' => 'Estafeta 1']);

        // 1er décembre : 2 articles (A et B) payés à la livraison, livrée, cash rapproché
        $o1 = $this->order('2026-12-01 10:00:00', 'cash_on_delivery', [[$this->shopA, 10000, 1000], [$this->shopB, 5000, 500]]);
        Delivery::create(['order_id' => $o1->id, 'courier_id' => $this->courier->id, 'status' => DeliveryStatus::Delivered,
            'cash_to_collect' => 16000, 'cash_collected' => 16000, 'cash_reconciled_at' => '2026-12-02 09:00:00']);
        // 3 décembre : Orange Money, boutique A
        $this->order('2026-12-03 10:00:00', 'orange_money', [[$this->shopA, 20000, 2000]]);
        // 3 décembre : annulée
        $this->order('2026-12-03 11:00:00', 'cash_on_delivery', [[$this->shopB, 99000, 9900]], 'cancelled');

        Payout::create(['shop_id' => $this->shopA->id, 'period_start' => '2026-12-01', 'period_end' => '2026-12-03',
            'gross_amount' => 30000, 'commission_amount' => 3000, 'net_amount' => 27000, 'status' => 'paid', 'method' => 'cash', 'paid_at' => now()]);
        Payout::create(['shop_id' => $this->shopB->id, 'period_start' => '2026-12-01', 'period_end' => '2026-12-03',
            'gross_amount' => 5000, 'commission_amount' => 500, 'net_amount' => 4500, 'status' => 'pending']);

        Sanctum::actingAs(User::factory()->admin()->create());
    }

    private function order(string $at, string $method, array $lines, string $itemStatus = 'delivered'): Order
    {
        $subtotal = array_sum(array_column($lines, 1));
        $order = Order::factory()->create([
            'status' => $itemStatus === 'cancelled' ? OrderStatus::Cancelled : OrderStatus::Delivered,
            'payment_method' => $method, 'subtotal' => $subtotal, 'delivery_fee' => 1000, 'total' => $subtotal + 1000,
        ]);
        $order->forceFill(['created_at' => $at])->saveQuietly();
        foreach ($lines as [$shop, $amount, $commission]) {
            OrderItem::create(['order_id' => $order->id, 'shop_id' => $shop->id, 'product_name' => 'Produto', 'unit_price' => $amount,
                'quantity' => 1, 'line_total' => $amount, 'commission_amount' => $commission, 'status' => $itemStatus]);
        }

        return $order;
    }

    public function test_sales_report_totals_exclude_cancelled_and_count_delivery_fees_once(): void
    {
        $this->getJson('/api/v1/admin/reports/sales')
            ->assertOk()
            ->assertJsonPath('summary.orders', 2)
            ->assertJsonPath('summary.items', 3)
            ->assertJsonPath('summary.gross', 35000)
            ->assertJsonPath('summary.commission', 3500)
            ->assertJsonPath('summary.seller_net', 31500)
            ->assertJsonPath('summary.delivery_fees', 2000)
            ->assertJsonPath('summary.kumpra_revenue', 5500)
            ->assertJsonCount(3, 'data')
            ->assertJsonPath('data.0.payment_method', 'orange_money');
    }

    public function test_sales_report_filters(): void
    {
        $this->getJson('/api/v1/admin/reports/sales?from=2026-12-02&to=2026-12-03')->assertJsonPath('summary.gross', 20000);
        $this->getJson("/api/v1/admin/reports/sales?shop_id={$this->shopB->id}")->assertJsonPath('summary.gross', 5000);
        $this->getJson('/api/v1/admin/reports/sales?payment_method=orange_money')->assertJsonPath('summary.items', 1);
        $this->getJson("/api/v1/admin/reports/sales?courier_id={$this->courier->id}")
            ->assertJsonPath('summary.items', 2)->assertJsonPath('data.0.courier', 'Estafeta 1');
        $this->getJson('/api/v1/admin/reports/sales?status=cancelled')->assertJsonPath('summary.gross', 99000);
        $this->getJson('/api/v1/admin/reports/sales?status=all')->assertJsonPath('summary.items', 4);
        $this->getJson('/api/v1/admin/reports/sales?status=nope')->assertJsonValidationErrors('status');
        $this->getJson('/api/v1/admin/reports/sales?from=2026-12-05&to=2026-12-01')->assertJsonValidationErrors('to');
        $this->getJson('/api/v1/admin/reports/sales?per_page=1')->assertJsonCount(1, 'data')->assertJsonPath('meta.last_page', 3);
    }

    public function test_deliveries_and_payouts_reports(): void
    {
        $this->getJson('/api/v1/admin/reports/deliveries')
            ->assertOk()
            ->assertJsonPath('summary.deliveries', 1)
            ->assertJsonPath('summary.collected', 16000)
            ->assertJsonPath('summary.reconciled', 16000)
            ->assertJsonPath('summary.not_reconciled', 0)
            ->assertJsonPath('data.0.difference', 0);

        $this->getJson('/api/v1/admin/reports/payouts')
            ->assertOk()
            ->assertJsonPath('summary.net', 31500)
            ->assertJsonPath('summary.paid', 27000)
            ->assertJsonPath('summary.to_pay', 4500);
        $this->getJson('/api/v1/admin/reports/payouts?status=pending')->assertJsonCount(1, 'data')->assertJsonPath('data.0.shop', 'Loja B');
    }

    public function test_reports_are_admin_only_and_unknown_type_is_404(): void
    {
        $this->getJson('/api/v1/admin/reports/stock')->assertNotFound();
        Sanctum::actingAs($this->courier);
        $this->getJson('/api/v1/admin/reports/sales')->assertForbidden();
    }
}
