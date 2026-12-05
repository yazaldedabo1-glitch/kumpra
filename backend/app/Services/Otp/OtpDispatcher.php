<?php

namespace App\Services\Otp;

use App\Contracts\OtpChannel;
use Illuminate\Support\Facades\Log;
use RuntimeException;
use Throwable;

/**
 * Essaie les canaux dans l'ordre configuré (OTP_CHANNELS, ex. « whatsapp,sms ») :
 * si un fournisseur refuse l'envoi, le canal suivant prend le relais.
 */
class OtpDispatcher
{
    /** @param  array<string, OtpChannel>  $channels  canaux dans l'ordre de préférence */
    public function __construct(private array $channels) {}

    /** @return string le canal effectivement utilisé */
    public function send(string $phone, string $code, string $locale, int $ttlMinutes, ?string $preferred = null): string
    {
        $order = array_keys($this->channels);

        // le client peut demander un canal précis (ex. « Recevoir par SMS ») : il passe en premier
        if ($preferred && isset($this->channels[$preferred])) {
            $order = [$preferred, ...array_diff($order, [$preferred])];
        }

        foreach ($order as $name) {
            try {
                $this->channels[$name]->sendCode($phone, $code, $locale, $ttlMinutes);

                return $name;
            } catch (Throwable $e) {
                Log::warning("Envoi du code par {$name} impossible : ".$e->getMessage(), ['phone' => $phone]);
            }
        }

        throw new RuntimeException('Aucun canal n\'a pu envoyer le code.');
    }

    /** @return array<int, string> */
    public function channelNames(): array
    {
        return array_keys($this->channels);
    }
}
