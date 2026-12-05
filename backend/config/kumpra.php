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

    'orders' => [
        'default_commission_bps' => (int) env('DEFAULT_COMMISSION_BPS', 1000), // 10 %
        // moyens de paiement proposés au client ; orange_money viendra ensuite
        'payment_methods' => ['cash_on_delivery'],
        'max_quantity_per_item' => 20,
    ],

    'delivery' => [
        // zone de livraison du MVP : Bissau (centre et rayon)
        'zone_center' => [11.8636, -15.5977],
        'zone_radius_km' => (float) env('DELIVERY_ZONE_RADIUS_KM', 15),
        'base_fee' => (int) env('DELIVERY_BASE_FEE', 1000), // XOF, première boutique
        'extra_shop_fee' => (int) env('DELIVERY_EXTRA_SHOP_FEE', 500), // XOF par boutique supplémentaire
    ],

    'locales' => ['pt', 'kea', 'fr'],
];
