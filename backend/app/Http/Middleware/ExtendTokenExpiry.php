<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Laravel\Sanctum\PersonalAccessToken;
use Symfony\Component\HttpFoundation\Response;

/**
 * Expiration glissante des jetons : chaque utilisation repousse la date d'expiration
 * (au plus une écriture par jour). Un jeton inutilisé pendant TOKEN_IDLE_DAYS jours ne marche plus.
 */
class ExtendTokenExpiry
{
    public function handle(Request $request, Closure $next): Response
    {
        $token = $request->user()?->currentAccessToken();

        if ($token instanceof PersonalAccessToken && $token->exists) {
            $days = config('kumpra.auth.token_idle_days');
            if (! $token->expires_at || $token->expires_at->lt(now()->addDays($days)->subDay())) {
                $token->forceFill(['expires_at' => now()->addDays($days)])->save();
            }
        }

        return $next($request);
    }
}
