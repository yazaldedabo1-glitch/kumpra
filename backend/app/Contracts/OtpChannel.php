<?php

namespace App\Contracts;

/** Canal d'envoi d'un code de connexion (WhatsApp, SMS…). */
interface OtpChannel
{
    /**
     * Envoie le code ; lève une exception si le fournisseur refuse l'envoi,
     * pour que le canal suivant prenne le relais.
     */
    public function sendCode(string $phone, string $code, string $locale, int $ttlMinutes): void;
}
