<?php

namespace Tests\Feature;

use App\Contracts\SmsSender;
use App\Enums\DeliveryStatus;
use App\Enums\OrderStatus;
use App\Enums\PaymentMethod;
use App\Models\Delivery;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Shop;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class PayoutTest extends TestCase
{
    use RefreshDatabase;

    private Shop $shop;

    private array $sms = [];

    protected function setUp(): void
    {
        parent::setUp();
        $this->shop = Shop::factory()->verified()->create(['name' => 'Loja Djassi']);
        $this->app->instance(SmsSender::class, new class($this->sms) implements SmsSender
        {
            public function __construct(private array &$sent) {}

            public function send(string $phone, string $message): void
            {
                $this->sent[] = compact('phone', 'message');
            }
        });
    }

    /** Commande livrée de [amount] (commission 10 %), cash rapproché ou non, ou payée par Orange Money. */
    private function sale(int $amount, bool $reconciled = true, PaymentMethod $method = PaymentMethod::CashOnDelivery, ?Shop $shop = null): OrderItem
    {
        $order = Order::factory()->create(['status' => OrderStatus::Delivered, 'payment_method' => $method, 'subtotal' => $amount, 'total' => $amount + 1000]);
        Delivery::create([
            'order_id' => $order->id, 'status' => DeliveryStatus::Delivered, 'cash_to_collect' => $method === PaymentMethod::CashOnDelivery ? $amount + 1000 : 0,
            'cash_collected' => $amount + 1000, 'delivered_at' => now()->subDay(), 'cash_reconciled_at' => $reconciled ? now() : null,
        ]);

        return OrderItem::create([
            'order_id' => $order->id, 'shop_id' => ($shop ?? $this->shop)->id, 'product_name' => 'Produto', 'unit_price' => $amount, 'quantity' => 1,
            'line_total' => $amount, 'commission_amount' => intdiv($amount, 10), 'status' => 'delivered',
        ]);
    }

    public function test_balance_counts_only_money_kumpra_has_received(): void
    {
        $this->sale(10000);                                          // cash remis par le livreur
        $this->sale(20000, method: PaymentMethod::OrangeMoney);      // payé en ligne
        $this->sale(5000, reconciled: false);                        // cash encore chez le livreur
        $pending = $this->sale(7000);
        $pending->update(['status' => 'confirmed']);                 // pas encore livré
        $pending->order->update(['status' => OrderStatus::Confirmed]);

        Sanctum::actingAs(User::factory()->admin()->create());
        $this->getJson('/api/v1/admin/payouts/balances')->assertOk()
            ->assertJsonPath('data.0.shop.name', 'Loja Djassi')
            ->assertJsonPath('data.0.items', 2)
            ->assertJsonPath('data.0.gross', 30000)
            ->assertJsonPath('data.0.commission', 3000)
            ->assertJsonPath('data.0.net', 27000)
            ->assertJsonPath('data.0.awaiting_cash', 4500);
    }

    public function test_admin_prepares_then_pays_a_payout_and_the_seller_is_told(): void
    {
        $a = $this->sale(10000);
        $b = $this->sale(20000, method: PaymentMethod::OrangeMoney);
        $other = $this->sale(9000, shop: Shop::factory()->verified()->create());
        Sanctum::actingAs(User::factory()->admin()->create());

        $id = $this->postJson('/api/v1/admin/payouts', ['shop_id' => $this->shop->id])->assertCreated()
            ->assertJsonPath('data.net_amount', 27000)
            ->assertJsonPath('data.commission_amount', 3000)
            ->assertJsonPath('data.status', 'pending')
            ->assertJsonPath('data.items_count', 2)
            ->json('data.id');
        $this->assertSame($id, $a->fresh()->payout_id);
        $this->assertSame($id, $b->fresh()->payout_id);
        $this->assertNull($other->fresh()->payout_id);

        // rien de plus à reverser tant qu'il n'y a pas de nouvelle vente
        $this->postJson('/api/v1/admin/payouts', ['shop_id' => $this->shop->id])->assertUnprocessable();

        $this->postJson("/api/v1/admin/payouts/{$id}/pay", ['method' => 'orange_money'])->assertUnprocessable(); // référence obligatoire
        $this->postJson("/api/v1/admin/payouts/{$id}/pay", ['method' => 'orange_money', 'reference' => 'OM-12345'])->assertOk()
            ->assertJsonPath('data.status', 'paid')
            ->assertJsonPath('data.reference', 'OM-12345');
        $this->assertSame($this->shop->phone, $this->sms[0]['phone']);
        $this->assertStringContainsString('27 000', $this->sms[0]['message']);

        $this->postJson("/api/v1/admin/payouts/{$id}/pay", ['method' => 'cash'])->assertUnprocessable();
        $this->deleteJson("/api/v1/admin/payouts/{$id}")->assertUnprocessable();
        $this->getJson('/api/v1/admin/payouts?status=paid')->assertOk()->assertJsonCount(1, 'data');
    }

    public function test_cancelling_an_unpaid_payout_releases_its_items(): void
    {
        $a = $this->sale(10000);
        Sanctum::actingAs(User::factory()->admin()->create());
        $id = $this->postJson('/api/v1/admin/payouts', ['shop_id' => $this->shop->id])->json('data.id');

        $this->deleteJson("/api/v1/admin/payouts/{$id}")->assertNoContent();
        $this->assertNull($a->fresh()->payout_id);
        $this->getJson('/api/v1/admin/payouts/balances')->assertJsonPath('data.0.net', 9000);
    }

    public function test_seller_sees_balance_and_history(): void
    {
        $this->sale(10000);
        $this->sale(5000, reconciled: false);
        Sanctum::actingAs(User::factory()->admin()->create());
        $this->postJson('/api/v1/admin/payouts', ['shop_id' => $this->shop->id])->assertCreated();
        $this->sale(20000, method: PaymentMethod::OrangeMoney);

        Sanctum::actingAs($this->shop->owner);
        $this->getJson('/api/v1/seller/payouts')->assertOk()
            ->assertJsonPath('data.balance.net', 18000)
            ->assertJsonPath('data.balance.awaiting_cash', 4500)
            ->assertJsonPath('data.balance.pending_payouts', 9000)
            ->assertJsonPath('data.payouts.0.net_amount', 9000)
            ->assertJsonPath('data.payouts.0.status', 'pending');

        $this->getJson('/api/v1/admin/payouts/balances')->assertForbidden();
    }
}
