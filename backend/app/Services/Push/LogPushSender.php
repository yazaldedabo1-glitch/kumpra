<?php

namespace App\Services\Push;

use App\Contracts\PushSender;
use Illuminate\Support\Facades\Log;

/** Développement : la notification est écrite dans les logs au lieu d'être envoyée. */
class LogPushSender implements PushSender
{
    public function send(string $token, string $title, string $body, array $data = []): void
    {
        Log::info('[push] '.substr($token, 0, 12)."… {$title} : {$body}", $data);
    }
}
