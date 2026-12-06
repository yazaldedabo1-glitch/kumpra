<?php

namespace App\Contracts;

use App\Models\Order;
use App\Models\Payment;
use App\Services\Payments\OrangeMoneySession;

/** Orange Money Web Payment : créer une demande de paiement, puis en lire le statut côté serveur. */
interface OrangeMoneyGateway
{
    public function initiate(Order $order, Payment $payment, string $notifyUrl, string $returnUrl): OrangeMoneySession;

    /** INITIATED, PENDING, SUCCESS, FAILED ou EXPIRED, lu chez Orange (jamais sur la seule parole du navigateur). */
    public function status(Order $order, Payment $payment): string;
}
