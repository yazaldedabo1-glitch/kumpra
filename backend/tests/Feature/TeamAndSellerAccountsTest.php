<?php

namespace Tests\Feature;

use App\Enums\UserRole;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

/** Compte propriétaire, création d'admins et de comptes vendeurs par l'équipe. */
class TeamAndSellerAccountsTest extends TestCase
{
    use RefreshDatabase;

    private function owner(): User
    {
        $owner = User::factory()->create(['role' => UserRole::Admin, 'phone' => '+245955074100']);
        $owner->forceFill(['is_owner' => true])->save();

        return $owner;
    }

    public function test_only_the_owner_creates_admins_who_then_log_in_with_the_temporary_password(): void
    {
        $owner = $this->owner();
        Sanctum::actingAs($owner);

        $res = $this->postJson('/api/v1/admin/team', ['name' => 'Fatu Admin', 'phone' => '955 22 33 44', 'email' => 'Fatu@Kumpra.gw'])
            ->assertCreated()->assertJsonPath('data.role', 'admin')->assertJsonPath('data.is_owner', false);
        $password = $res->json('password');
        $this->assertSame(10, strlen($password));
        $this->postJson('/api/v1/admin/team', ['name' => 'Outra', 'phone' => '955223344'])->assertUnprocessable()->assertJsonValidationErrors('phone');

        $this->getJson('/api/v1/admin/team')->assertOk()->assertJsonCount(2, 'data')->assertJsonPath('data.0.is_owner', true);

        $this->app['auth']->forgetGuards();
        $this->postJson('/api/v1/auth/login', ['login' => 'fatu@kumpra.gw', 'password' => $password])->assertOk()->assertJsonPath('user.role', 'admin');

        // un admin ordinaire ne crée pas d'admin et ne touche pas au propriétaire
        $admin = User::where('phone', '+245955223344')->first();
        Sanctum::actingAs($admin);
        $this->postJson('/api/v1/admin/team', ['name' => 'Intrus', 'phone' => '955000777'])->assertForbidden();
        $this->postJson("/api/v1/admin/team/{$owner->id}/deactivate")->assertForbidden();
        $this->postJson("/api/v1/admin/users/{$owner->id}/password")->assertForbidden();
        $this->assertTrue($owner->fresh()->is_active);
    }

    public function test_owner_deactivates_and_reactivates_an_admin_but_never_itself(): void
    {
        $owner = $this->owner();
        $admin = User::factory()->create(['role' => UserRole::Admin]);
        $admin->createToken('web');
        Sanctum::actingAs($owner);

        $this->postJson("/api/v1/admin/team/{$admin->id}/deactivate")->assertOk()->assertJsonPath('data.is_active', false);
        $this->assertSame(0, $admin->tokens()->count());
        $this->postJson("/api/v1/admin/team/{$admin->id}/activate")->assertOk()->assertJsonPath('data.is_active', true);
        $this->postJson("/api/v1/admin/team/{$owner->id}/deactivate")->assertForbidden();
        $this->postJson("/api/v1/admin/users/{$admin->id}/password")->assertOk()->assertJsonStructure(['password']);
        $this->postJson("/api/v1/admin/users/{$owner->id}/password")->assertForbidden();
    }

    public function test_an_admin_creates_a_seller_with_a_verified_shop(): void
    {
        $this->owner();
        $admin = User::factory()->create(['role' => UserRole::Admin]);
        Sanctum::actingAs($admin);

        $res = $this->postJson('/api/v1/admin/sellers', [
            'name' => 'Mariama Djaló', 'phone' => '955 66 77 88', 'shop_name' => 'Loja da Mariama', 'neighborhood' => 'Bandim',
        ])->assertCreated()->assertJsonPath('data.status', 'verified')->assertJsonPath('data.name', 'Loja da Mariama');
        $password = $res->json('password');

        $seller = User::where('phone', '+245955667788')->first();
        $this->assertSame(UserRole::Seller, $seller->role);
        $this->assertSame(1, $seller->shops()->count());

        $this->postJson('/api/v1/admin/sellers', [
            'name' => 'Outra', 'phone' => '955667788', 'shop_name' => 'Outra loja', 'neighborhood' => 'Bandim',
        ])->assertUnprocessable()->assertJsonValidationErrors('phone');

        $this->app['auth']->forgetGuards();
        $token = $this->postJson('/api/v1/auth/login', ['login' => '955667788', 'password' => $password])->assertOk()->json('token');
        $this->withToken($token)->getJson('/api/v1/seller/shop')->assertOk()->assertJsonPath('data.name', 'Loja da Mariama');
    }

    public function test_the_first_admin_becomes_owner_and_shows_in_me(): void
    {
        $owner = $this->owner();
        Sanctum::actingAs($owner);
        $this->getJson('/api/v1/me')->assertOk()->assertJsonPath('data.is_owner', true);
    }
}
