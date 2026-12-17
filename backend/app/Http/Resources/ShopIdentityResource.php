<?php

namespace App\Http\Resources;

use App\Models\ShopIdentity;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Résumé du dossier d'identité : ce qui a été envoyé, jamais les fichiers eux-mêmes
 * (l'admin les ouvre par /admin/shops/{id}/identity/{front|back|selfie}).
 *
 * @mixin ShopIdentity
 */
class ShopIdentityResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'document_type' => $this->document_type,
            'document_number' => $this->document_number,
            'has_front' => $this->front_path !== null,
            'has_back' => $this->back_path !== null,
            'has_selfie' => $this->selfie_path !== null,
            'complete' => $this->isComplete(),
            'missing' => $this->missing(),
            'submitted_at' => $this->submitted_at,
            'updated_at' => $this->updated_at,
        ];
    }
}
