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

    // jetons de connexion (Sanctum) : ils expirent après N jours sans utilisation.
    // Un client ou un livreur actif n'est jamais déconnecté ; un téléphone perdu ou oublié perd l'accès.
    'auth' => [
        'token_idle_days' => (int) env('TOKEN_IDLE_DAYS', 60),
    ],

    // messages de suivi : « push,sms » une fois Firebase configuré (docs/notifications-push.md),
    // « whatsapp,sms » une fois les modèles approuvés par Meta (docs/notifications-whatsapp.md)
    'notifications' => [
        'channels' => array_values(array_filter(array_map('trim', explode(',', env('NOTIFY_CHANNELS', 'sms'))))),
        // « log » écrit la notification dans les logs, « fcm » l'envoie par Firebase Cloud Messaging
        'push_driver' => env('PUSH_DRIVER', 'log'),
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

    // dossier d'identité des vendeurs : disque PRIVÉ (jamais servi publiquement)
    'identity' => [
        'disk' => env('IDENTITY_DISK', 'local'),
        'image_max_px' => 1600, // assez pour lire le nom et le numéro de la pièce
        'image_quality' => 82, // JPEG
        'max_image_kb' => 8192,
        'max_video_kb' => 10240, // limite d'envoi du serveur : 10 Mo par fichier
    ],

    // contrat vendeur (resources/contracts/seller/{version}/{pt,kea,fr}.md) : à accepter avant la validation.
    // Nouvelle version = nouveau dossier + changer ici ; les vendeurs l'acceptent à leur prochaine connexion.
    'seller_contract' => [
        'version' => env('SELLER_CONTRACT_VERSION', '2026-12'),
        'company' => env('SELLER_CONTRACT_COMPANY', 'Kumpra'), // raison sociale, NIF et adresse une fois la société créée
        'confirm_hours' => 2, // délai pour confirmer une commande (voir dashboard.late_seller_minutes)
    ],

    'orders' => [
        'default_commission_bps' => (int) env('DEFAULT_COMMISSION_BPS', 1000), // 10 %
        // moyens de paiement proposés au client (séparés par des virgules)
        'payment_methods' => array_values(array_filter(explode(',', (string) env('PAYMENT_METHODS', 'cash_on_delivery,orange_money')))),
        'max_quantity_per_item' => 20,
        // le vendeur est prévenu quand une vente laisse ce stock ou moins sur une variante (-1 : jamais, sauf rupture)
        'low_stock_threshold' => (int) env('LOW_STOCK_THRESHOLD', 2),
    ],

    'payments' => [
        // fake : Orange Money simulé sur ce serveur ; orange : vraie API Orange (clés dans services.orange_money)
        'orange_money_driver' => env('ORANGE_MONEY_DRIVER', 'fake'),
        // commande annulée et stock rendu si le paiement n'est pas fait dans ce délai
        'expire_minutes' => (int) env('ORANGE_MONEY_EXPIRE_MINUTES', 30),
        // page où Orange renvoie le client après paiement (site ou lien profond de l'app)
        'return_url' => env('ORANGE_MONEY_RETURN_URL'),
    ],

    'delivery' => [
        // zone de livraison du MVP : Bissau (centre et rayon)
        'zone_center' => [11.8636, -15.5977],
        'zone_radius_km' => (float) env('DELIVERY_ZONE_RADIUS_KM', 15),
        'base_fee' => (int) env('DELIVERY_BASE_FEE', 1000), // XOF, première boutique
        'extra_shop_fee' => (int) env('DELIVERY_EXTRA_SHOP_FEE', 500), // XOF par boutique supplémentaire
        // délai (minutes) d'un quartier sans réglage : commande → porte, et trajet à moto après récupération
        'default_estimate' => ['min' => 60, 'max' => 180, 'ride' => 30],
        // heures de livraison (heure de Bissau) : une commande passée à partir de l'heure limite
        // (ou avant l'ouverture) est livrée le jour suivant à partir de l'heure d'ouverture
        'timezone' => env('DELIVERY_TIMEZONE', 'Africa/Bissau'),
        'opening_hour' => (int) env('DELIVERY_OPENING_HOUR', 8),
        'cutoff_hour' => (int) env('DELIVERY_CUTOFF_HOUR', 16),
    ],

    // tableau admin du jour : fuseau de Bissau et seuils de retard (minutes)
    'dashboard' => [
        'timezone' => env('DASHBOARD_TIMEZONE', 'Africa/Bissau'),
        'late_seller_minutes' => (int) env('LATE_SELLER_MINUTES', 120), // commande pas encore acceptée par le vendeur
        'late_assign_minutes' => (int) env('LATE_ASSIGN_MINUTES', 60), // commande prête sans livreur
        'late_delivery_minutes' => (int) env('LATE_DELIVERY_MINUTES', 180), // colis récupéré mais pas livré
    ],

    'locales' => ['pt', 'kea', 'fr'],

    // sauvegarde nocturne de la base (php artisan kumpra:backup-db)
    'backup' => [
        'path' => env('BACKUP_PATH'), // vide : storage/app/backups
        'keep_days' => (int) env('BACKUP_KEEP_DAYS', 14),
        'mysqldump' => env('MYSQLDUMP_PATH', 'mysqldump'),
    ],

    // planificateur en retard au-delà de ce délai (secondes) : signalé par /api/v1/health
    'scheduler_late_after' => 600,

    // suggestions de produits (docs/suggestions.md) : historique de navigation gardé N jours puis effacé
    'recommendations' => [
        'keep_days' => (int) env('RECOMMENDATIONS_KEEP_DAYS', 180),
    ],
];
