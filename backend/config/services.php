<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Third Party Services
    |--------------------------------------------------------------------------
    |
    | This file is for storing the credentials for third party services such
    | as Resend, Postmark, AWS, and more. This file provides the de facto
    | location for this type of information, allowing packages to have
    | a conventional file to locate the various service credentials.
    |
    */

    'postmark' => [
        'key' => env('POSTMARK_API_KEY'),
    ],

    'resend' => [
        'key' => env('RESEND_API_KEY'),
    ],

    'ses' => [
        'key' => env('AWS_ACCESS_KEY_ID'),
        'secret' => env('AWS_SECRET_ACCESS_KEY'),
        'region' => env('AWS_DEFAULT_REGION', 'us-east-1'),
    ],

    'slack' => [
        'notifications' => [
            'bot_user_oauth_token' => env('SLACK_BOT_USER_OAUTH_TOKEN'),
            'channel' => env('SLACK_BOT_USER_DEFAULT_CHANNEL'),
        ],
    ],

    // codes de connexion par WhatsApp (Meta Cloud API)
    'whatsapp' => [
        'token' => env('WHATSAPP_TOKEN'),
        'phone_number_id' => env('WHATSAPP_PHONE_NUMBER_ID'),
        'api_version' => env('WHATSAPP_API_VERSION', 'v23.0'),
        'otp_template' => env('WHATSAPP_OTP_TEMPLATE', 'kumpra_otp'),
        // langue du modèle WhatsApp selon la langue de l'utilisateur (pas de kriol chez Meta)
        'languages' => ['pt' => 'pt_PT', 'kea' => 'pt_PT', 'fr' => 'fr'],
    ],

    'esmsafrica' => [
        'api_key' => env('ESMSAFRICA_API_KEY'),
        'sender_id' => env('ESMSAFRICA_SENDER_ID', 'Kumpra'),
        'base_url' => env('ESMSAFRICA_BASE_URL', 'https://sms.esmsafrica.io'),
    ],

    // Orange Money Web Payment (developer.orange.com) ; bac à sable : chemin /dev et devise OUV
    'orange_money' => [
        'client_id' => env('ORANGE_MONEY_CLIENT_ID'),
        'client_secret' => env('ORANGE_MONEY_CLIENT_SECRET'),
        'merchant_key' => env('ORANGE_MONEY_MERCHANT_KEY'),
        'base_url' => env('ORANGE_MONEY_BASE_URL', 'https://api.orange.com'),
        'webpay_path' => env('ORANGE_MONEY_WEBPAY_PATH', '/orange-money-webpay/dev/v1'),
        'currency' => env('ORANGE_MONEY_CURRENCY', 'OUV'),
        'lang' => env('ORANGE_MONEY_LANG', 'fr'),
    ],

];
