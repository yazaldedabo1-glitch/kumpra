<?php

namespace App\Services;

use App\Exceptions\OtpThrottledException;
use App\Models\OtpCode;
use App\Services\Otp\OtpDispatcher;
use Illuminate\Support\Facades\Hash;
use RuntimeException;

class OtpService
{
    public function __construct(private OtpDispatcher $dispatcher) {}

    /**
     * Génère un code, l'enregistre (haché) et l'envoie (WhatsApp, SMS… selon OTP_CHANNELS).
     *
     * @return string le canal utilisé
     *
     * @throws OtpThrottledException si le numéro a demandé un code trop récemment ou trop souvent
     */
    public function send(string $phone, string $locale, ?string $channel = null): string
    {
        $config = config('kumpra.otp');

        $last = OtpCode::where('phone', $phone)->latest('id')->first();
        if ($last && $last->created_at->diffInSeconds(now()) < $config['resend_cooldown_seconds']) {
            throw new OtpThrottledException(
                (int) ceil($config['resend_cooldown_seconds'] - $last->created_at->diffInSeconds(now()))
            );
        }

        $sentLastHour = OtpCode::where('phone', $phone)->where('created_at', '>', now()->subHour())->count();
        if ($sentLastHour >= $config['max_per_hour']) {
            throw new OtpThrottledException(3600);
        }

        // un seul code valide à la fois
        OtpCode::where('phone', $phone)->usable()->update(['consumed_at' => now()]);

        $code = str_pad((string) random_int(0, 10 ** $config['length'] - 1), $config['length'], '0', STR_PAD_LEFT);

        $otp = OtpCode::create([
            'phone' => $phone,
            'code_hash' => Hash::make($code),
            'expires_at' => now()->addMinutes($config['ttl_minutes']),
        ]);

        try {
            return $this->dispatcher->send($phone, $code, $locale, $config['ttl_minutes'], $channel);
        } catch (RuntimeException) {
            // aucun canal n'a fonctionné : le code n'existe pas, le client peut réessayer tout de suite
            $otp->delete();

            abort(503, __('auth.otp_send_failed'));
        }
    }

    /** Vérifie le code ; il ne peut servir qu'une fois et accepte un nombre limité d'essais. */
    public function verify(string $phone, string $code): bool
    {
        $otp = OtpCode::where('phone', $phone)->usable()->latest('id')->first();

        if (! $otp || $otp->attempts >= config('kumpra.otp.max_attempts')) {
            return false;
        }

        if (! Hash::check($code, $otp->code_hash)) {
            $otp->increment('attempts');

            return false;
        }

        $otp->update(['consumed_at' => now()]);

        return true;
    }
}
