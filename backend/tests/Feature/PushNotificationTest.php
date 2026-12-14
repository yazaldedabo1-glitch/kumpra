<?php

namespace Tests\Feature;

use App\Contracts\PushSender;
use App\Contracts\SmsSender;
use App\Models\DeviceToken;
use App\Models\User;
use App\Services\Notifications\Notifier;
use App\Services\Push\FcmPushSender;
use App\Services\Push\InvalidPushToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class PushNotificationTest extends TestCase
{
    use RefreshDatabase;

    private array $sms = [];

    private array $pushed = [];

    private function notifier(array $invalid = []): Notifier
    {
        $sms = new class($this->sms) implements SmsSender
        {
            public function __construct(private array &$sent) {}

            public function send(string $phone, string $message): void
            {
                $this->sent[] = $phone;
            }
        };
        $push = new class($this->pushed, $invalid) implements PushSender
        {
            public function __construct(private array &$sent, private array $invalid) {}

            public function send(string $token, string $title, string $body, array $data = []): void
            {
                if (in_array($token, $this->invalid, true)) {
                    throw new InvalidPushToken('UNREGISTERED');
                }
                $this->sent[] = compact('token', 'title', 'body', 'data');
            }
        };

        return new Notifier($sms, ['push', 'sms'], [], $push);
    }

    public function test_app_registers_and_removes_its_phone(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $this->postJson('/api/v1/devices', ['token' => 'fcm-abc', 'app' => 'courier'])->assertNoContent();
        $this->postJson('/api/v1/devices', ['token' => 'fcm-abc', 'app' => 'courier'])->assertNoContent();
        $this->assertSame(1, $user->deviceTokens()->count());
        $this->assertSame('courier', $user->deviceTokens()->first()->app);

        // même téléphone, autre compte : le jeton change de propriétaire
        $other = User::factory()->create();
        Sanctum::actingAs($other);
        $this->postJson('/api/v1/devices', ['token' => 'fcm-abc'])->assertNoContent();
        $this->assertSame(0, $user->deviceTokens()->count());

        $this->deleteJson('/api/v1/devices', ['token' => 'fcm-abc'])->assertNoContent();
        $this->assertSame(0, DeviceToken::count());
        $this->postJson('/api/v1/devices', ['token' => ''])->assertUnprocessable();
    }

    public function test_logout_forgets_the_phone(): void
    {
        $user = User::factory()->create();
        $token = $user->createToken('app')->plainTextToken;
        $user->deviceTokens()->create(['token' => 'fcm-xyz']);

        $this->withToken($token)->postJson('/api/v1/auth/logout', ['device_token' => 'fcm-xyz'])->assertNoContent();
        $this->assertSame(0, DeviceToken::count());
    }

    public function test_push_first_then_sms_only_without_app(): void
    {
        $withApp = User::factory()->create(['phone' => '+245955000001']);
        $withApp->deviceTokens()->create(['token' => 'fcm-1']);
        User::factory()->create(['phone' => '+245955000002']);

        $notifier = $this->notifier();
        $this->assertSame('push', $notifier->send('+245955000001', 'pt', 'orders.sms_confirmed', ['reference' => 'KP-ABC234']));
        $this->assertSame('sms', $notifier->send('+245955000002', 'pt', 'orders.sms_confirmed', ['reference' => 'KP-ABC235']));

        $this->assertCount(1, $this->pushed);
        $this->assertSame('Kumpra', $this->pushed[0]['title']);
        $this->assertStringContainsString('KP-ABC234', $this->pushed[0]['body']);
        $this->assertSame(['key' => 'orders.sms_confirmed', 'reference' => 'KP-ABC234'], $this->pushed[0]['data']);
        $this->assertSame(['+245955000002'], $this->sms);
    }

    public function test_uninstalled_app_token_is_removed_and_sms_sent(): void
    {
        $user = User::factory()->create(['phone' => '+245955000003']);
        $user->deviceTokens()->create(['token' => 'fcm-old']);

        $this->assertSame('sms', $this->notifier(invalid: ['fcm-old'])->send('+245955000003', 'pt', 'orders.sms_confirmed', ['reference' => 'KP-ABC236']));
        $this->assertSame(0, DeviceToken::count());
        $this->assertSame(['+245955000003'], $this->sms);
    }

    public function test_team_messages_never_fall_back_to_sms(): void
    {
        User::factory()->create(['phone' => '+245955000004']);
        $courier = User::factory()->create(['phone' => '+245955000005']);
        $courier->deviceTokens()->create(['token' => 'fcm-courier']);

        $notifier = $this->notifier();
        $this->assertNull($notifier->send('+245955000004', 'pt', 'delivery.push_courier_assigned', ['reference' => 'KP-1', 'neighborhood' => 'Pluba'], only: ['push']));
        $this->assertSame('push', $notifier->send('+245955000005', 'pt', 'delivery.push_courier_assigned', ['reference' => 'KP-2', 'neighborhood' => 'Pluba'], only: ['push']));
        $this->assertSame([], $this->sms);
        $this->assertSame('Nova entrega KP-2 para Pluba. Abra a app Kumpra Estafeta.', $this->pushed[0]['body']);
    }

    public function test_fcm_sender_signs_in_with_the_service_account_and_sends(): void
    {
        $key = openssl_pkey_new(['private_key_bits' => 2048, 'private_key_type' => OPENSSL_KEYTYPE_RSA]);
        openssl_pkey_export($key, $pem);
        $account = json_encode(['type' => 'service_account', 'project_id' => 'kumpra-test', 'client_email' => 'push@kumpra-test.iam.gserviceaccount.com', 'private_key' => $pem]);

        Http::fake([
            'oauth2.googleapis.com/token' => Http::response(['access_token' => 'ya29.test', 'expires_in' => 3599]),
            'fcm.googleapis.com/*' => Http::sequence()
                ->push(['name' => 'projects/kumpra-test/messages/1'])
                ->push(['error' => ['status' => 'NOT_FOUND', 'details' => [['errorCode' => 'UNREGISTERED']]]], 404),
        ]);

        $sender = new FcmPushSender(['project_id' => null, 'credentials' => $account]);
        $sender->send('fcm-1', 'Kumpra', 'Encomenda confirmada', ['reference' => 'KP-ABC234']);

        Http::assertSent(function (Request $request) use ($key) {
            if ($request->url() !== 'https://oauth2.googleapis.com/token') {
                return false;
            }
            [$head, $claims, $signature] = explode('.', $request['assertion']);
            $decode = fn ($v) => base64_decode(strtr($v, '-_', '+/'));

            return json_decode($decode($claims), true)['scope'] === 'https://www.googleapis.com/auth/firebase.messaging'
                && openssl_verify("{$head}.{$claims}", $decode($signature), openssl_pkey_get_details($key)['key'], OPENSSL_ALGO_SHA256) === 1;
        });
        Http::assertSent(fn (Request $request) => $request->url() === 'https://fcm.googleapis.com/v1/projects/kumpra-test/messages:send'
            && $request->hasHeader('Authorization', 'Bearer ya29.test')
            && $request['message']['token'] === 'fcm-1'
            && $request['message']['data'] === ['reference' => 'KP-ABC234']
            && $request['message']['android']['notification']['icon'] === 'ic_stat_kumpra'
            && $request['message']['android']['notification']['color'] === '#0F6B4F');

        $this->expectException(InvalidPushToken::class);
        $sender->send('fcm-gone', 'Kumpra', 'Teste');
    }
}
