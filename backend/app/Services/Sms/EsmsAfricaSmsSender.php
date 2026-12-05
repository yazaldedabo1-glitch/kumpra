<?php

namespace App\Services\Sms;

use App\Contracts\SmsSender;
use Illuminate\Support\Facades\Http;
use RuntimeException;

/**
 * Envoi de SMS via eSMS Africa.
 *
 * @see https://docs.esmsafrica.io/docs/api-reference/sms/send
 */
class EsmsAfricaSmsSender implements SmsSender
{
    public function __construct(private array $config) {}

    public function send(string $phone, string $message): void
    {
        if (empty($this->config['api_key'])) {
            throw new RuntimeException('eSMS Africa non configuré (ESMSAFRICA_API_KEY).');
        }

        Http::withToken($this->config['api_key'])
            ->timeout(10)
            ->post(rtrim($this->config['base_url'], '/').'/api/messages/send', array_filter([
                'to' => $phone,
                'text' => $message,
                'sender_id' => $this->config['sender_id'] ?: null,
            ]))
            ->throw();
    }
}
