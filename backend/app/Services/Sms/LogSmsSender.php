<?php

namespace App\Services\Sms;

use App\Contracts\SmsSender;
use Illuminate\Support\Facades\Log;

/** Pilote de développement : le SMS est écrit dans les logs au lieu d'être envoyé. */
class LogSmsSender implements SmsSender
{
    public function send(string $phone, string $message): void
    {
        Log::info('[SMS] '.$phone.' : '.$message);
    }
}
