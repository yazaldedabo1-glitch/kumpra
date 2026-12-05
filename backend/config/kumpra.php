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

    'images' => [
        // « public » en local, « s3 » (compatible S3) en production
        'disk' => env('IMAGES_DISK', 'public'),
        'large' => 1200, // côté le plus long, en pixels
        'thumb' => 400, // vignette carrée
        'quality' => 75, // qualité WebP
        'max_per_product' => 8,
        'max_upload_kb' => 8192,
    ],

    'locales' => ['pt', 'kea', 'fr'],
];
