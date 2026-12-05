<?php

namespace App\Support;

/**
 * Numéros mobiles de Guinée-Bissau : indicatif +245 suivi de 9 chiffres commençant par 9.
 */
class PhoneNumber
{
    public const COUNTRY_CODE = '245';

    /**
     * Normalise un numéro saisi (« 955 12 34 56 », « 00245955123456 », « +245 955-123-456 »)
     * au format E.164 (« +245955123456 »). Renvoie null si le numéro n'est pas valide.
     */
    public static function normalize(?string $input): ?string
    {
        if ($input === null) {
            return null;
        }

        $digits = preg_replace('/\D+/', '', $input);

        if (str_starts_with($digits, '00')) {
            $digits = substr($digits, 2);
        }

        if (strlen($digits) === 9) {
            $digits = self::COUNTRY_CODE.$digits;
        }

        if (! preg_match('/^'.self::COUNTRY_CODE.'9\d{8}$/', $digits)) {
            return null;
        }

        return '+'.$digits;
    }
}
