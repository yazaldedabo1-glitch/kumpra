<?php

namespace Tests\Feature;

use App\Enums\UserRole;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\RateLimiter;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

/** Connexion par mot de passe (téléphone ou e-mail), sans SMS. */
class PasswordAuthTest extends TestCase
{
    use RefreshDatabase;

    public function test_register_then_login_with_phone_or_email(): void
    {
        $this->postJson('/api/v1/auth/register', [
            'name' => 'Aminata', 'phone' => '955 12 34 56', 'email' => 'Aminata@Exemplo.gw',
            'password' => 'segredo123', 'password_confirmation' => 'segredo123',
        ])->assertCreated()->assertJsonPath('user.phone', '+245955123456')
            ->assertJsonPath('user.role', 'customer')->assertJsonPath('user.has_password', true);

        $this->postJson('/api/v1/auth/login', ['login' => '955123456', 'password' => 'segredo123'])->assertOk()->assertJsonStructure(['token', 'user']);
        $this->postJson('/api/v1/auth/login', ['login' => 'aminata@exemplo.gw', 'password' => 'segredo123'])->assertOk();
        $this->postJson('/api/v1/auth/login', ['login' => '955123456', 'password' => 'errado999'])->assertUnprocessable()->assertJsonValidationErrors('login');
        $this->postJson('/api/v1/auth/login', ['login' => 'ninguem@exemplo.gw', 'password' => 'segredo123'])->assertUnprocessable();
    }

    public function test_register_cannot_take_over_an_existing_number_or_email(): void
    {
        User::factory()->create(['phone' => '+245955000201', 'role' => UserRole::Courier, 'password' => null]);
        User::factory()->create(['phone' => '+245955000999', 'email' => 'loja@exemplo.gw']);

        $body = ['name' => 'Xé', 'password' => 'segredo123', 'password_confirmation' => 'segredo123'];
        $this->postJson('/api/v1/auth/register', $body + ['phone' => '955000201'])->assertUnprocessable()->assertJsonValidationErrors('phone');
        $this->postJson('/api/v1/auth/register', $body + ['phone' => '955000300', 'email' => 'LOJA@exemplo.gw'])->assertUnprocessable()->assertJsonValidationErrors('email');
        $this->postJson('/api/v1/auth/register', ['name' => 'X', 'phone' => '955000301', 'password' => 'curta', 'password_confirmation' => 'curta'])->assertUnprocessable();
        // sans mot de passe, le compte du livreur ne s'ouvre pas par /login
        $this->postJson('/api/v1/auth/login', ['login' => '955000201', 'password' => ''])->assertUnprocessable();
    }

    public function test_too_many_wrong_passwords_are_blocked(): void
    {
        User::factory()->create(['phone' => '+245955123456', 'password' => 'segredo123']);
        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/v1/auth/login', ['login' => '955123456', 'password' => 'errado'.$i])->assertUnprocessable();
        }
        // même le bon mot de passe est refusé pendant le blocage
        $this->postJson('/api/v1/auth/login', ['login' => '955123456', 'password' => 'segredo123'])
            ->assertUnprocessable()->assertJsonPath('errors.login.0', fn ($m) => str_contains($m, 'min'));
        RateLimiter::clear('login:'.sha1('955123456'));
    }

    public function test_choose_then_change_password_and_disabled_account(): void
    {
        $user = User::factory()->create(['phone' => '+245955123456', 'password' => null]);
        Sanctum::actingAs($user);
        $this->getJson('/api/v1/me')->assertJsonPath('data.has_password', false);
        // premier mot de passe : l'ancien n'est pas demandé
        $this->putJson('/api/v1/me/password', ['password' => 'segredo123', 'password_confirmation' => 'segredo123'])->assertNoContent();
        $this->putJson('/api/v1/me/password', ['password' => 'novo-segredo', 'password_confirmation' => 'novo-segredo'])->assertUnprocessable()->assertJsonValidationErrors('current_password');
        $this->putJson('/api/v1/me/password', ['current_password' => 'segredo123', 'password' => 'novo-segredo', 'password_confirmation' => 'novo-segredo'])->assertNoContent();

        $user->update(['is_active' => false]);
        $this->postJson('/api/v1/auth/login', ['login' => '955123456', 'password' => 'novo-segredo'])->assertUnprocessable();
    }

    public function test_admin_gives_a_temporary_password_to_a_courier(): void
    {
        $courier = User::factory()->create(['phone' => '+245955000201', 'role' => UserRole::Courier, 'password' => null]);
        $admin = User::factory()->admin()->create();
        Sanctum::actingAs($admin);
        $password = $this->postJson("/api/v1/admin/users/{$courier->id}/password")->assertOk()->json('password');
        $this->assertSame(10, strlen($password));
        $this->postJson("/api/v1/admin/users/{$admin->id}/password")->assertForbidden();

        $this->app['auth']->forgetGuards();
        $this->postJson('/api/v1/auth/login', ['login' => '955000201', 'password' => $password])->assertOk()->assertJsonPath('user.role', 'courier');
    }
}
