<?php

namespace Tests\Feature;

use App\Contracts\SmsSender;
use App\Enums\UserRole;
use App\Models\OtpCode;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class PhoneAuthTest extends TestCase
{
    use RefreshDatabase;

    /** @var array<int, array{phone: string, message: string}> */
    private array $sent = [];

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
    }

    private function lastCode(): string
    {
        preg_match('/\b(\d{6})\b/', end($this->sent)['message'], $m);

        return $m[1];
    }

    public function test_requesting_a_code_sends_an_sms_in_the_requested_language(): void
    {
        $this->postJson('/api/v1/auth/otp/request', ['phone' => '955 12 34 56'], ['Accept-Language' => 'fr'])
            ->assertStatus(202)
            ->assertJson(['phone' => '+245955123456', 'expires_in' => 600]);

        $this->assertCount(1, $this->sent);
        $this->assertSame('+245955123456', $this->sent[0]['phone']);
        $this->assertStringContainsString('votre code est', $this->sent[0]['message']);
        $this->assertNotSame($this->lastCode(), OtpCode::first()->code_hash, 'Le code ne doit pas être stocké en clair');
    }

    public function test_portuguese_is_the_default_language(): void
    {
        $this->postJson('/api/v1/auth/otp/request', ['phone' => '955123456'])->assertStatus(202);

        $this->assertStringContainsString('o seu código é', $this->sent[0]['message']);
    }

    public function test_invalid_phone_is_rejected(): void
    {
        $this->postJson('/api/v1/auth/otp/request', ['phone' => '+33612345678'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('phone');

        $this->assertEmpty($this->sent);
    }

    public function test_new_customer_signs_up_with_the_code(): void
    {
        $this->postJson('/api/v1/auth/otp/request', ['phone' => '955123456']);

        $response = $this->postJson('/api/v1/auth/otp/verify', [
            'phone' => '+245955123456',
            'code' => $this->lastCode(),
            'name' => 'Aminata',
            'device_name' => 'Tecno Spark',
        ])->assertCreated()
            ->assertJsonPath('is_new', true)
            ->assertJsonPath('user.phone', '+245955123456')
            ->assertJsonPath('user.role', UserRole::Customer->value);

        $user = User::where('phone', '+245955123456')->first();
        $this->assertNotNull($user->phone_verified_at);
        $this->assertSame('Aminata', $user->name);

        $this->withToken($response->json('token'))
            ->getJson('/api/v1/me')
            ->assertOk()
            ->assertJsonPath('data.phone', '+245955123456');
    }

    public function test_existing_user_logs_in_and_keeps_role(): void
    {
        User::factory()->seller()->create(['phone' => '+245955123456']);
        $this->postJson('/api/v1/auth/otp/request', ['phone' => '955123456']);

        $this->postJson('/api/v1/auth/otp/verify', ['phone' => '955123456', 'code' => $this->lastCode()])
            ->assertOk()
            ->assertJsonPath('is_new', false)
            ->assertJsonPath('user.role', UserRole::Seller->value);

        $this->assertSame(1, User::count());
    }

    public function test_wrong_code_is_rejected_and_code_locks_after_max_attempts(): void
    {
        $this->postJson('/api/v1/auth/otp/request', ['phone' => '955123456']);
        $good = $this->lastCode();
        $bad = $good === '000000' ? '111111' : '000000';

        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/v1/auth/otp/verify', ['phone' => '955123456', 'code' => $bad])
                ->assertUnprocessable()
                ->assertJsonValidationErrors('code');
        }

        // même le bon code est refusé une fois le nombre d'essais atteint
        $this->postJson('/api/v1/auth/otp/verify', ['phone' => '955123456', 'code' => $good])->assertUnprocessable();
        $this->assertSame(0, User::count());
    }

    public function test_code_works_only_once_and_expires(): void
    {
        $this->postJson('/api/v1/auth/otp/request', ['phone' => '955123456']);
        $code = $this->lastCode();

        $this->postJson('/api/v1/auth/otp/verify', ['phone' => '955123456', 'code' => $code])->assertCreated();
        $this->postJson('/api/v1/auth/otp/verify', ['phone' => '955123456', 'code' => $code])->assertUnprocessable();

        $this->travel(2)->minutes();
        $this->postJson('/api/v1/auth/otp/request', ['phone' => '955123456']);
        $code = $this->lastCode();
        $this->travel(11)->minutes();
        $this->postJson('/api/v1/auth/otp/verify', ['phone' => '955123456', 'code' => $code])->assertUnprocessable();
    }

    public function test_resend_is_throttled(): void
    {
        $this->postJson('/api/v1/auth/otp/request', ['phone' => '955123456'])->assertStatus(202);
        $this->postJson('/api/v1/auth/otp/request', ['phone' => '955123456'])
            ->assertStatus(429)
            ->assertHeader('Retry-After');

        $this->travel(61)->seconds();
        $this->postJson('/api/v1/auth/otp/request', ['phone' => '955123456'])->assertStatus(202);
        $this->assertCount(2, $this->sent);
    }

    public function test_new_code_invalidates_the_previous_one(): void
    {
        $this->postJson('/api/v1/auth/otp/request', ['phone' => '955123456']);
        $first = $this->lastCode();
        $this->travel(61)->seconds();
        $this->postJson('/api/v1/auth/otp/request', ['phone' => '955123456']);

        if ($first !== $this->lastCode()) {
            $this->postJson('/api/v1/auth/otp/verify', ['phone' => '955123456', 'code' => $first])->assertUnprocessable();
        }
        $this->postJson('/api/v1/auth/otp/verify', ['phone' => '955123456', 'code' => $this->lastCode()])->assertCreated();
    }

    public function test_disabled_account_cannot_log_in(): void
    {
        User::factory()->create(['phone' => '+245955123456', 'is_active' => false]);
        $this->postJson('/api/v1/auth/otp/request', ['phone' => '955123456']);

        $this->postJson('/api/v1/auth/otp/verify', ['phone' => '955123456', 'code' => $this->lastCode()])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('phone');
    }

    public function test_logout_revokes_the_token(): void
    {
        $user = User::factory()->create();
        $token = $user->createToken('mobile')->plainTextToken;

        $this->withToken($token)->postJson('/api/v1/auth/logout')->assertNoContent();

        $this->assertSame(0, $user->tokens()->count());
    }
}
