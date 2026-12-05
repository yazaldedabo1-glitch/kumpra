<?php

return [
    'otp' => [
        'length' => 6,
        'ttl_minutes' => (int) env('OTP_TTL_MINUTES', 10),
        'max_attempts' => 5, // essais de saisie par code
        'resend_cooldown_seconds' => 60, // délai minimal entre deux envois au même numéro
        'max_per_hour' => 5, // envois maximum par numéro et par heure
        // canaux d'envoi du code, dans l'ordre : le suivant sert de secours (ex. « whatsapp,sms »)
        'channels' => array_values(array_filter(array_map('trim', explode(',', env('OTP_CHANNELS', 'sms'))))),
    ],

    'sms' => [
        // « log » écrit le SMS dans les logs (développement), « esmsafrica » l'envoie réellement
        'driver' => env('SMS_DRIVER', 'log'),
    ],

    'locales' => ['pt', 'kea', 'fr'],
];
