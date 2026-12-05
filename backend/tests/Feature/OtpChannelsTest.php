<?php

namespace Tests\Feature;

use App\Models\OtpCode;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class OtpChannelsTest extends TestCase
{
    use RefreshDatabase;

    private const WHATSAPP_URL = 'graph.facebook.com/*';

    private const ESMS_URL = 'sms.esmsafrica.io/*';

    protected function setUp(): void
    {
        parent::setUp();

        config([
            'kumpra.otp.channels' => ['whatsapp', 'sms'],
            'kumpra.sms.driver' => 'esmsafrica',
            'services.whatsapp.token' => 'test-token',
            'services.whatsapp.phone_number_id' => '123456',
            'services.esmsafrica.api_key' => 'esms_test_key',
        ]);
    }

    public function test_code_goes_by_whatsapp_template_first(): void
    {
        Http::fake([self::WHATSAPP_URL => Http::response(['messages' => [['id' => 'wamid.1']]]), self::ESMS_URL => Http::response()]);

        $this->postJson('/api/v1/auth/otp/request', ['phone' => '955123456'], ['Accept-Language' => 'kea'])
            ->assertStatus(202)
            ->assertJsonPath('channel', 'whatsapp')
            ->assertJsonPath('message', 'No manda bu un kodigu pa WhatsApp.');

        Http::assertSentCount(1);
        Http::assertSent(function (Request $request) {
            $template = $request['template'];

            return str_contains($request->url(), '/123456/messages')
                && $request->hasHeader('Authorization', 'Bearer test-token')
                && $request['to'] === '245955123456'
                && $template['name'] === 'kumpra_otp'
                && $template['language']['code'] === 'pt_PT' // kriol → portugais chez Meta
                && preg_match('/^\d{6}$/', $template['components'][0]['parameters'][0]['text'])
                && $template['components'][1]['parameters'][0]['text'] === $template['components'][0]['parameters'][0]['text'];
        });
    }

    public function test_falls_back_to_esmsafrica_when_whatsapp_fails(): void
    {
        Http::fake([
            self::WHATSAPP_URL => Http::response(['error' => ['message' => 'Template not approved']], 400),
            self::ESMS_URL => Http::response(['id' => 'msg_1', 'status' => 'submitted']),
        ]);

        $this->postJson('/api/v1/auth/otp/request', ['phone' => '955123456'], ['Accept-Language' => 'fr'])
            ->assertStatus(202)
            ->assertJsonPath('channel', 'sms');

        Http::assertSent(fn (Request $request) => $request->url() === 'https://sms.esmsafrica.io/api/messages/send'
            && $request->hasHeader('Authorization', 'Bearer esms_test_key')
            && $request['to'] === '+245955123456'
            && $request['sender_id'] === 'Kumpra'
            && str_contains($request['text'], 'votre code est'));
    }

    public function test_customer_can_ask_for_sms_directly(): void
    {
        Http::fake([self::WHATSAPP_URL => Http::response(), self::ESMS_URL => Http::response(['id' => 'msg_1'])]);

        $this->postJson('/api/v1/auth/otp/request', ['phone' => '955123456', 'channel' => 'sms'])
            ->assertStatus(202)
            ->assertJsonPath('channel', 'sms');

        Http::assertNotSent(fn (Request $request) => str_contains($request->url(), 'graph.facebook.com'));
    }

    public function test_unknown_channel_is_rejected(): void
    {
        $this->postJson('/api/v1/auth/otp/request', ['phone' => '955123456', 'channel' => 'pigeon'])
            ->assertJsonValidationErrors('channel');
    }

    public function test_all_channels_failing_returns_503_and_keeps_no_code(): void
    {
        Http::fake([
            self::WHATSAPP_URL => Http::sequence()->push([], 500)->push(['messages' => [['id' => 'wamid.2']]]),
            self::ESMS_URL => Http::response([], 500),
        ]);

        $this->postJson('/api/v1/auth/otp/request', ['phone' => '955123456'])->assertStatus(503);

        $this->assertSame(0, OtpCode::count());
        // pas de délai d'attente imposé puisque rien n'a été envoyé
        $this->postJson('/api/v1/auth/otp/request', ['phone' => '955123456'])->assertStatus(202);
    }

    public function test_missing_credentials_skip_to_next_channel(): void
    {
        config(['services.whatsapp.token' => null]);
        Http::fake([self::ESMS_URL => Http::response(['id' => 'msg_1'])]);

        $this->postJson('/api/v1/auth/otp/request', ['phone' => '955123456'])
            ->assertStatus(202)
            ->assertJsonPath('channel', 'sms');
    }
}
