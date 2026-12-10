<?php

namespace Tests\Feature;

use App\Models\User;
use App\Providers\AppServiceProvider;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class SecurityTest extends TestCase
{
    use RefreshDatabase;

    public function test_responses_carry_security_headers(): void
    {
        $this->getJson('/api/v1/health')
            ->assertOk()
            ->assertHeader('X-Content-Type-Options', 'nosniff')
            ->assertHeader('X-Frame-Options', 'DENY')
            ->assertHeader('Referrer-Policy', 'strict-origin-when-cross-origin');
    }

    public function test_tokens_expire_after_idle_period_and_slide_when_used(): void
    {
        config(['kumpra.auth.token_idle_days' => 60]);
        $user = User::factory()->create();
        $plain = $user->createToken('mobile', expiresAt: now()->addDays(10))->plainTextToken;

        // utilisé : la date d'expiration est repoussée à 60 jours
        $this->withToken($plain)->getJson('/api/v1/me')->assertOk();
        $this->assertTrue($user->tokens()->first()->expires_at->gt(now()->addDays(59)));

        // inutilisé pendant plus de 60 jours : refusé
        $this->app['auth']->forgetGuards();
        $this->travel(61)->days();
        $this->withToken($plain)->getJson('/api/v1/me')->assertUnauthorized();
    }

    public function test_old_tokens_without_expiry_get_one_on_first_use(): void
    {
        $user = User::factory()->create();
        $plain = $user->createToken('mobile')->plainTextToken;

        $this->withToken($plain)->getJson('/api/v1/me')->assertOk();

        $this->assertNotNull($user->tokens()->first()->expires_at);
    }

    public function test_debug_mode_is_forced_off_in_production(): void
    {
        config(['app.debug' => true]);
        $this->app['env'] = 'production';

        (new AppServiceProvider($this->app))->boot();

        $this->assertFalse(config('app.debug'));
    }
}
