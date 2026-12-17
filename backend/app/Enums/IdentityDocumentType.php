<?php

namespace App\Enums;

enum IdentityDocumentType: string
{
    case NationalId = 'national_id'; // carte d'identité : recto et verso
    case Passport = 'passport'; // passeport : page photo seulement

    public function needsBack(): bool
    {
        return $this === self::NationalId;
    }
}
