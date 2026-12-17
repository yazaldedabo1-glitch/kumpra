<?php

namespace App\Http\Resources;

use App\Models\SellerAgreement;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Contrat accepté, sans le texte (la copie se télécharge en PDF).
 *
 * @mixin SellerAgreement
 */
class SellerAgreementResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'version' => $this->version,
            'current' => $this->isCurrent(),
            'locale' => $this->locale,
            'signer_name' => $this->signer_name,
            'phone' => $this->phone,
            'accepted_at' => $this->accepted_at,
            'ip' => $this->ip,
            'channel' => $this->channel,
            'body_sha256' => $this->body_sha256,
        ];
    }
}
