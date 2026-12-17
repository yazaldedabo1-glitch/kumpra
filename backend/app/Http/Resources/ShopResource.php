<?php

namespace App\Http\Resources;

use App\Models\Shop;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin Shop */
class ShopResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'slug' => $this->slug,
            'description' => $this->description,
            'phone' => $this->phone,
            'whatsapp' => $this->whatsapp,
            'neighborhood' => $this->neighborhood,
            'logo_url' => $this->logo_path ? asset('storage/'.$this->logo_path) : null,
            'status' => $this->status,
            'status_reason' => $this->status_reason,
            'verified_at' => $this->verified_at,
            'rating' => $this->when(array_key_exists('rating', $this->getAttributes()), fn () => $this->getAttributes()['rating']),
            'owner' => new UserResource($this->whenLoaded('owner')),
            // dossier d'identité : seulement pour le vendeur lui-même et l'admin (relation chargée par eux)
            'identity' => $this->whenLoaded('identity', fn () => new ShopIdentityResource($this->identity ?? $this->identity()->make())),
            // contrat vendeur accepté (même visibilité que le dossier d'identité)
            'contract' => $this->whenLoaded('agreement', fn () => $this->agreement ? new SellerAgreementResource($this->agreement) : null),
            'created_at' => $this->created_at,
        ];
    }
}
