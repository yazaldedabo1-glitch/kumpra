<?php

namespace App\Services\Payments;

/** Réponse d'Orange à la création d'un paiement. */
final readonly class OrangeMoneySession
{
    public function __construct(
        public string $payToken,
        public string $paymentUrl,
        public string $notifToken,
    ) {}
}
