<?php

namespace App\Services\Notifications;

use App\Contracts\PushSender;
use App\Contracts\SmsSender;
use App\Models\DeviceToken;
use App\Services\Push\InvalidPushToken;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use RuntimeException;
use Throwable;

/**
 * Messages de suivi (commande, livraison, boutique) : canaux essayés dans l'ordre (push, WhatsApp, SMS),
 * le premier qui réussit gagne. La notification push est gratuite : avec « push,sms », le SMS ne part
 * que si la personne n'a pas l'app installée (aucun téléphone enregistré) ou si l'envoi échoue.
 *
 * WhatsApp n'accepte, pour un message envoyé à l'initiative de Kumpra, que des modèles (templates)
 * « Utility » approuvés par Meta. Chaque clé de message a son modèle, dont les variables {{1}}, {{2}}…
 * suivent l'ordre des paramètres passés ici (voir docs/notifications-whatsapp.md).
 * Un envoi qui échoue ne bloque jamais l'action qui l'a déclenché.
 */
class Notifier
{
    /** @param  array<int, string>  $channels  ordre des canaux, ex. ['push', 'whatsapp', 'sms'] */
    public function __construct(private SmsSender $sms, private array $channels, private array $whatsapp, private ?PushSender $push = null) {}

    /**
     * @param  array<string, scalar|null>  $params  dans l'ordre des variables du modèle WhatsApp
     * @param  array<int, string>|null  $only  canaux permis pour ce message (ex. ['push'] pour l'équipe), dans l'ordre configuré
     */
    public function send(?string $phone, ?string $locale, string $key, array $params = [], ?array $only = null): ?string
    {
        if (! $phone) {
            return null;
        }
        $locale = $locale ?: 'pt';

        $channels = $only === null ? $this->channels : array_values(array_intersect($this->channels, $only));
        foreach ($channels as $channel) {
            try {
                match ($channel) {
                    'push' => $this->sendPush($phone, $locale, $key, $params),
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

    /** Envoie à tous les téléphones de la personne ; échoue si aucun ne l'a reçue. */
    private function sendPush(string $phone, string $locale, string $key, array $params): void
    {
        if (! $this->push) {
            throw new RuntimeException('push non configuré');
        }
        $tokens = DeviceToken::whereHas('user', fn ($q) => $q->where('phone', $phone))->get();
        if ($tokens->isEmpty()) {
            throw new RuntimeException('aucun téléphone enregistré');
        }

        $data = array_filter([
            'key' => $key,
            'reference' => isset($params['reference']) ? (string) $params['reference'] : null,
            'product' => isset($params['product']) ? (string) $params['product'] : null, // slug : l'app ouvre la fiche
        ]);
        $delivered = 0;
        foreach ($tokens as $device) {
            try {
                $this->push->send($device->token, 'Kumpra', __($key, $params, $locale), $data);
                $delivered++;
            } catch (InvalidPushToken) {
                $device->delete(); // app désinstallée ou jeton remplacé
            }
        }
        if ($delivered === 0) {
            throw new RuntimeException('aucun téléphone joignable');
        }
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
