<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/** Choisit la langue de la réponse : utilisateur connecté, sinon en-tête Accept-Language, sinon portugais. */
class SetLocale
{
    public function handle(Request $request, Closure $next): Response
    {
        $supported = config('kumpra.locales');

        $locale = $request->user('sanctum')?->locale
            ?? $request->getPreferredLanguage($supported)
            ?? config('app.locale');

        app()->setLocale(in_array($locale, $supported, true) ? $locale : 'pt');

        return $next($request);
    }
}
