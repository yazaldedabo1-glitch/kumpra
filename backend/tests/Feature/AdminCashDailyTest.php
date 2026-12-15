<?php

namespace Tests\Feature;

use App\Enums\DeliveryStatus;
use App\Models\Delivery;
use App\Models\Order;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AdminCashDailyTest extends TestCase
{
    use RefreshDatabase;

    private User $braima;

    private User $sadjo;

    protected function setUp(): void
    {
        parent::setUp();
        Carbon::setTestNow('2026-12-10 18:00:00');
        $this->braima = User::factory()->create(['role' => 'courier', 'name' => 'Braima']);
        $this->sadjo = User::factory()->create(['role' => 'courier', 'name' => 'Sadjo']);
    }

    protected function tearDown(): void
    {
        Carbon::setTestNow();
        parent::tearDown();
    }

    private function delivery(User $courier, string $at, int $expected, ?int $collected, DeliveryStatus $status = DeliveryStatus::Delivered, bool $reconciled = false): Delivery
    {
        return Delivery::create(['order_id' => Order::factory()->create()->id, 'courier_id' => $courier->id, 'status' => $status,
            'cash_to_collect' => $expected, 'cash_collected' => $collected, 'assigned_at' => $at, 'delivered_at' => $at,
            'cash_reconciled_at' => $reconciled ? now() : null]);
    }

    public function test_groups_by_courier_and_day_with_difference(): void
    {
        $this->delivery($this->braima, '2026-12-10 09:00', 10000, 10000);
        $this->delivery($this->braima, '2026-12-10 15:00', 5000, 3000); // il manque 2 000
        $this->delivery($this->braima, '2026-12-09 11:00', 7000, 7000, reconciled: true);
        $this->delivery($this->sadjo, '2026-12-10 10:00', 4000, 4500);
        $this->delivery($this->sadjo, '2026-12-10 12:00', 4000, null, DeliveryStatus::Failed); // pas livrée : ignorée
        $this->delivery($this->sadjo, '2026-11-01 10:00', 4000, 4000); // hors période

        Sanctum::actingAs(User::factory()->admin()->create());
        $res = $this->getJson('/api/v1/admin/cash/daily')->assertOk();

        $res->assertJsonPath('from', '2026-11-27')->assertJsonPath('to', '2026-12-10')->assertJsonCount(3, 'data');
        $res->assertJsonPath('data.0', ['day' => '2026-12-10', 'courier' => ['id' => $this->braima->id, 'name' => 'Braima', 'phone' => $this->braima->phone],
            'deliveries' => 2, 'expected' => 15000, 'collected' => 13000, 'difference' => -2000, 'pending_deliveries' => 2, 'pending_amount' => 13000]);
        $res->assertJsonPath('data.1.courier.name', 'Sadjo')->assertJsonPath('data.1.difference', 500);
        $res->assertJsonPath('data.2.day', '2026-12-09')->assertJsonPath('data.2.pending_deliveries', 0);

        $this->getJson('/api/v1/admin/cash/daily?courier_id='.$this->sadjo->id.'&from=2026-11-01')->assertJsonCount(2, 'data');
    }

    public function test_reconciles_a_whole_day_for_one_courier(): void
    {
        $a = $this->delivery($this->braima, '2026-12-10 09:00', 10000, 10000);
        $b = $this->delivery($this->braima, '2026-12-10 15:00', 5000, 5000);
        $other = $this->delivery($this->braima, '2026-12-09 15:00', 5000, 5000);
        $sadjo = $this->delivery($this->sadjo, '2026-12-10 15:00', 5000, 5000);

        Sanctum::actingAs(User::factory()->admin()->create());
        $this->postJson('/api/v1/admin/cash/reconcile-day', ['courier_id' => $this->braima->id, 'day' => '2026-12-10'])
            ->assertOk()->assertJson(['reconciled' => 2]);

        $this->assertNotNull($a->fresh()->cash_reconciled_at);
        $this->assertNotNull($b->fresh()->cash_reconciled_at);
        $this->assertNull($other->fresh()->cash_reconciled_at);
        $this->assertNull($sadjo->fresh()->cash_reconciled_at);
        $this->postJson('/api/v1/admin/cash/reconcile-day', ['courier_id' => $this->braima->id, 'day' => '10/12/2026'])->assertUnprocessable();
    }

    public function test_couriers_cannot_see_it(): void
    {
        Sanctum::actingAs($this->braima);
        $this->getJson('/api/v1/admin/cash/daily')->assertForbidden();
    }
}
