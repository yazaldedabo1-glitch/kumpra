<?php

namespace App\Contracts;

interface SmsSender
{
    /** Envoie un SMS au numéro donné (format E.164). */
    public function send(string $phone, string $message): void;
}
