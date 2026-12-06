<?php

namespace App\Contracts;

use App\Services\Push\InvalidPushToken;

/** Envoie une notification push à un téléphone (jeton FCM). */
interface PushSender
{
    /**
     * @param  array<string, string>  $data  données pour l'app (ex. référence de commande à ouvrir)
     *
     * @throws InvalidPushToken quand le jeton n'est plus valide (app désinstallée…)
     */
    public function send(string $token, string $title, string $body, array $data = []): void;
}
