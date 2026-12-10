<?php

namespace Tests\Feature;

use App\Models\Order;
use App\Models\Product;
use App\Models\ProductVariant;
use App\Models\Shop;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AccountTest extends TestCase
{
    use RefreshDatabase;

    public function test_customer_updates_name_and_email(): void
    {
        $user = User::factory()->create(['name' => 'Aissatu', 'email' => null]);
        User::factory()->create(['email' => 'pris@example.com']);
        Sanctum::actingAs($user);

        $this->patchJson('/api/v1/me', ['name' => 'Aissatu Baldé', 'email' => 'aissatu@example.com'])
            ->assertOk()
            ->assertJsonPath('data.name', 'Aissatu Baldé')
            ->assertJsonPath('data.email', 'aissatu@example.com');

        $this->patchJson('/api/v1/me', ['email' => 'pris@example.com'])->assertUnprocessable()->assertJsonValidationErrors('email');
        $this->patchJson('/api/v1/me', ['email' => null])->assertOk()->assertJsonPath('data.email', null);
    }

    public function test_customer_closes_account_and_personal_data_is_erased(): void
    {
        $user = User::factory()->create(['name' => 'Aissatu', 'email' => 'a@example.com']);
        $order = Order::factory()->create(['user_id' => $user->id, 'status' => 'delivered']);
        $product = Product::factory()->for(Shop::factory()->verified()->create())->create();
        ProductVariant::factory()->for($product)->create();
        $user->favoriteProducts()->attach($product);
        $token = $user->createToken('phone')->plainTextToken;

        $this->withToken($token)->deleteJson('/api/v1/me')->assertNoContent();

        $user->refresh();
        $this->assertNull($user->name);
        $this->assertNull($user->email);
        $this->assertSame('deleted-'.$user->id, $user->phone);
        $this->assertFalse($user->is_active);
        $this->assertSame(0, $user->tokens()->count());
        $this->assertSame(0, $user->favoriteProducts()->count());
        $this->assertDatabaseHas('orders', ['id' => $order->id]); // gardée pour la comptabilité
    }

    public function test_account_with_open_orders_or_staff_role_cannot_be_closed(): void
    {
        $user = User::factory()->create();
        Order::factory()->create(['user_id' => $user->id, 'status' => 'out_for_delivery']);
        Sanctum::actingAs($user);
        $this->deleteJson('/api/v1/me')->assertUnprocessable()->assertJsonValidationErrors('account');

        Sanctum::actingAs(User::factory()->seller()->create());
        $this->deleteJson('/api/v1/me')->assertUnprocessable()->assertJsonValidationErrors('account');
    }
}
