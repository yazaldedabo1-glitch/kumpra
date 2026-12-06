<?php

namespace App\Services\Notifications;

use App\Contracts\SmsSender;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use RuntimeException;
use Throwable;

/**
 * Messages de suivi (commande, livraison, boutique) : WhatsApp d'abord si activé, SMS en secours.
 *
 * WhatsApp n'accepte, pour un message envoyé à l'initiative de Kumpra, que des modèles (templates)
 * « Utility » approuvés par Meta. Chaque clé de message a son modèle, dont les variables {{1}}, {{2}}…
 * suivent l'ordre des paramètres passés ici (voir docs/notifications-whatsapp.md).
 * Un envoi qui échoue ne bloque jamais l'action qui l'a déclenché.
 */
class Notifier
{
    /** @param  array<int, string>  $channels  ordre des canaux, ex. ['whatsapp', 'sms'] */
    public function __construct(private SmsSender $sms, private array $channels, private array $whatsapp) {}

    /** @param  array<string, scalar|null>  $params  dans l'ordre des variables du modèle WhatsApp */
    public function send(?string $phone, ?string $locale, string $key, array $params = []): ?string
    {
        if (! $phone) {
            return null;
        }
        $locale = $locale ?: 'pt';

        foreach ($this->channels as $channel) {
            try {
                match ($channel) {
                    'whatsapp' => $this->sendWhatsApp($phone, $locale, $key, $params),
                    'sms' => $this->sms->send($phone, __($key, $params, $locale)),
                    default => throw new RuntimeException("Canal inconnu : {$channel}"),
                };

                return $channel;
            } catch (Throwable $e) {
                Log::warning("Message {$key} non envoyé par {$channel} : ".$e->getMessage());
            }
        }

        return null;
    }

    private function sendWhatsApp(string $phone, string $locale, string $key, array $params): void
    {
        $template = $this->whatsapp['templates'][$key] ?? null;
        if (! $template) {
            throw new RuntimeException('pas de modèle WhatsApp pour ce message');
        }
        if (empty($this->whatsapp['token']) || empty($this->whatsapp['phone_number_id'])) {
            throw new RuntimeException('WhatsApp non configuré');
        }

        $url = sprintf('https://graph.facebook.com/%s/%s/messages', $this->whatsapp['api_version'], $this->whatsapp['phone_number_id']);

        Http::withToken($this->whatsapp['token'])
            ->timeout(10)
            ->post($url, [
                'messaging_product' => 'whatsapp',
                'to' => ltrim($phone, '+'),
                'type' => 'template',
                'template' => [
                    'name' => $template,
                    'language' => ['code' => $this->whatsapp['languages'][$locale] ?? $this->whatsapp['languages']['pt']],
                    'components' => $params === [] ? [] : [[
                        'type' => 'body',
                        'parameters' => array_map(fn ($value) => ['type' => 'text', 'text' => (string) $value], array_values($params)),
                    ]],
                ],
            ])
            ->throw();
    }
}
