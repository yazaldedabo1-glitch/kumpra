<?php

namespace App\Services\Push;

use App\Contracts\PushSender;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use RuntimeException;

/**
 * Firebase Cloud Messaging, API HTTP v1. Firebase ne sert que de canal d'envoi vers Android :
 * aucune donnée Kumpra n'y est stockée. Authentification par compte de service Google
 * (fichier JSON téléchargé dans la console Firebase, voir docs/notifications-push.md).
 */
class FcmPushSender implements PushSender
{
    private const SCOPE = 'https://www.googleapis.com/auth/firebase.messaging';

    /** @param  array{project_id?: string|null, credentials?: string|null}  $config */
    public function __construct(private array $config) {}

    public function send(string $token, string $title, string $body, array $data = []): void
    {
        $account = $this->account();
        $project = $this->config['project_id'] ?: $account['project_id'];

        $response = Http::withToken($this->accessToken($account))
            ->timeout(10)
            ->post("https://fcm.googleapis.com/v1/projects/{$project}/messages:send", ['message' => [
                'token' => $token,
                'notification' => ['title' => $title, 'body' => $body],
                'data' => array_map('strval', $data),
                // priorité haute : la notification arrive même si le téléphone économise la batterie
                // icône (sac « k » blanc) et couleur Kumpra, comme le logo dans les notifications Facebook
                'android' => ['priority' => 'high', 'notification' => ['channel_id' => 'kumpra_orders', 'icon' => 'ic_stat_kumpra', 'color' => '#0F6B4F']],
            ]]);

        $status = $response->json('error.details.0.errorCode') ?? $response->json('error.status');
        if ($response->status() === 404 || in_array($status, ['UNREGISTERED', 'INVALID_ARGUMENT'], true)) {
            throw new InvalidPushToken("jeton refusé par FCM ({$status})");
        }
        $response->throw();
    }

    /** @return array{client_email: string, private_key: string, project_id: string, token_uri?: string} */
    private function account(): array
    {
        $raw = $this->config['credentials'] ?? null;
        if (! $raw) {
            throw new RuntimeException('FCM non configuré (FCM_CREDENTIALS)');
        }
        // chemin du fichier JSON, ou contenu JSON directement
        $json = str_starts_with(ltrim($raw), '{') ? $raw : @file_get_contents($raw);
        $account = $json ? json_decode($json, true) : null;
        if (! is_array($account) || empty($account['client_email']) || empty($account['private_key'])) {
            throw new RuntimeException('compte de service FCM illisible');
        }

        return $account;
    }

    /** Jeton OAuth2 (valable 1 h), gardé en cache 50 minutes. */
    private function accessToken(array $account): string
    {
        return Cache::remember('fcm.access_token.'.md5($account['client_email']), now()->addMinutes(50), function () use ($account) {
            $uri = $account['token_uri'] ?? 'https://oauth2.googleapis.com/token';
            $now = time();
            $segments = [
                $this->base64(json_encode(['alg' => 'RS256', 'typ' => 'JWT'])),
                $this->base64(json_encode(['iss' => $account['client_email'], 'scope' => self::SCOPE, 'aud' => $uri, 'iat' => $now, 'exp' => $now + 3600])),
            ];
            if (! openssl_sign(implode('.', $segments), $signature, $account['private_key'], OPENSSL_ALGO_SHA256)) {
                throw new RuntimeException('signature du compte de service impossible');
            }
            $assertion = implode('.', [...$segments, $this->base64($signature)]);

            return Http::asForm()->timeout(10)->post($uri, [
                'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                'assertion' => $assertion,
            ])->throw()->json('access_token') ?? throw new RuntimeException('pas de jeton OAuth FCM');
        });
    }

    private function base64(string $value): string
    {
        return rtrim(strtr(base64_encode($value), '+/', '-_'), '=');
    }
}
