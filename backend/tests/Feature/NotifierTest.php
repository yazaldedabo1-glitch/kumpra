<?php

namespace Tests\Feature;

use App\Contracts\SmsSender;
use App\Services\Notifications\Notifier;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use RuntimeException;
use Tests\TestCase;

class NotifierTest extends TestCase
{
    private array $sent = [];

    private array $whatsapp = [
        'token' => 'test-token',
        'phone_number_id' => '123',
        'api_version' => 'v23.0',
        'languages' => ['pt' => 'pt_PT', 'kea' => 'pt_PT', 'fr' => 'fr'],
        'templates' => ['orders.sms_confirmed' => 'kumpra_encomenda_confirmada', 'delivery.sms_on_the_way' => 'kumpra_entrega_a_caminho'],
    ];

    private function sms(bool $fails = false): SmsSender
    {
        return new class($this->sent, $fails) implements SmsSender
        {
            public function __construct(private array &$sent, private bool $fails) {}

            public function send(string $phone, string $message): void
            {
                if ($this->fails) {
                    throw new RuntimeException('opérateur indisponible');
                }
                $this->sent[] = compact('phone', 'message');
            }
        };
    }

    public function test_sms_only_by_default(): void
    {
        $channel = (new Notifier($this->sms(), ['sms'], $this->whatsapp))->send('+245955123456', 'fr', 'orders.sms_confirmed', ['reference' => 'KP-ABC234']);

        $this->assertSame('sms', $channel);
        $this->assertStringContainsString('KP-ABC234', $this->sent[0]['message']);
    }

    public function test_whatsapp_template_with_parameters_in_order(): void
    {
        Http::fake(['graph.facebook.com/*' => Http::response(['messages' => [['id' => 'wamid.1']]])]);

        $channel = (new Notifier($this->sms(), ['whatsapp', 'sms'], $this->whatsapp))
            ->send('+245955123456', 'kea', 'delivery.sms_on_the_way', ['reference' => 'KP-ABC234', 'courier' => 'Braima', 'phone' => '+245955000201']);

        $this->assertSame('whatsapp', $channel);
        $this->assertSame([], $this->sent);
        Http::assertSent(function (Request $request) {
            return $request->url() === 'https://graph.facebook.com/v23.0/123/messages'
                && $request['to'] === '245955123456'
                && $request['template']['name'] === 'kumpra_entrega_a_caminho'
                && $request['template']['language']['code'] === 'pt_PT'
                && array_column($request['template']['components'][0]['parameters'], 'text') === ['KP-ABC234', 'Braima', '+245955000201'];
        });
    }

    public function test_falls_back_to_sms_when_whatsapp_fails_or_has_no_template(): void
    {
        Http::fake(['graph.facebook.com/*' => Http::response(['error' => ['message' => 'not on WhatsApp']], 400)]);
        $notifier = new Notifier($this->sms(), ['whatsapp', 'sms'], $this->whatsapp);

        $this->assertSame('sms', $notifier->send('+245955123456', 'pt', 'orders.sms_confirmed', ['reference' => 'KP-1']));
        $this->assertSame('sms', $notifier->send('+245955123456', 'pt', 'shops.sms_approved', ['shop' => 'Loja', 'reason' => null]));
        $this->assertCount(2, $this->sent);
        Http::assertSentCount(1); // pas d'appel WhatsApp sans modèle
    }

    public function test_never_throws_when_every_channel_fails(): void
    {
        $this->assertNull((new Notifier($this->sms(fails: true), ['sms'], $this->whatsapp))->send('+245955123456', 'pt', 'orders.sms_confirmed', ['reference' => 'KP-1']));
        $this->assertNull((new Notifier($this->sms(), ['sms'], $this->whatsapp))->send(null, 'pt', 'orders.sms_confirmed'));
    }
}
