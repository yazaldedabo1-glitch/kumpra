<?php

namespace App\Services\Otp;

use App\Contracts\OtpChannel;
use App\Contracts\SmsSender;

/** Code envoyé par SMS, texte traduit dans la langue de l'utilisateur. */
class SmsOtpChannel implements OtpChannel
{
    public function __construct(private SmsSender $sms) {}

    public function sendCode(string $phone, string $code, string $locale, int $ttlMinutes): void
    {
        $this->sms->send($phone, __('auth.otp_sms', ['code' => $code, 'minutes' => $ttlMinutes], $locale));
    }
}
