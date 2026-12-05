<?php

namespace App\Exceptions;

use Illuminate\Http\JsonResponse;
use RuntimeException;

class OtpThrottledException extends RuntimeException
{
    public function __construct(public readonly int $retryAfter)
    {
        parent::__construct('OTP throttled');
    }

    public function render(): JsonResponse
    {
        return response()->json([
            'message' => __('auth.otp_throttled', ['seconds' => $this->retryAfter]),
            'retry_after' => $this->retryAfter,
        ], 429, ['Retry-After' => $this->retryAfter]);
    }
}
