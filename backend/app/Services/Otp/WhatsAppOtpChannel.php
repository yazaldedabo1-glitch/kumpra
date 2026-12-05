<?php

namespace App\Services\Otp;

use App\Contracts\OtpChannel;
use Illuminate\Support\Facades\Http;
use RuntimeException;

/**
 * Code envoyé par WhatsApp via la Meta Cloud API, avec un modèle (template) de catégorie
 * « Authentication » approuvé par Meta, comportant un bouton « copier le code ».
 *
 * @see https://developers.facebook.com/docs/whatsapp/business-management-api/authentication-templates
 */
class WhatsAppOtpChannel implements OtpChannel
{
    public function __construct(private array $config) {}

    public function sendCode(string $phone, string $code, string $locale, int $ttlMinutes): void
    {
        if (empty($this->config['token']) || empty($this->config['phone_number_id'])) {
            throw new RuntimeException('WhatsApp non configuré (WHATSAPP_TOKEN, WHATSAPP_PHONE_NUMBER_ID).');
        }

        $url = sprintf(
            'https://graph.facebook.com/%s/%s/messages',
            $this->config['api_version'],
            $this->config['phone_number_id'],
        );

        Http::withToken($this->config['token'])
            ->timeout(10)
            ->post($url, [
                'messaging_product' => 'whatsapp',
                'to' => ltrim($phone, '+'),
                'type' => 'template',
                'template' => [
                    'name' => $this->config['otp_template'],
                    // le kriol n'existe pas chez Meta : repli sur le portugais
                    'language' => ['code' => $this->config['languages'][$locale] ?? $this->config['languages']['pt']],
                    'components' => [
                        ['type' => 'body', 'parameters' => [['type' => 'text', 'text' => $code]]],
                        ['type' => 'button', 'sub_type' => 'url', 'index' => '0', 'parameters' => [['type' => 'text', 'text' => $code]]],
                    ],
                ],
            ])
            ->throw();
    }
}
