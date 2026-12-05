<?php

namespace App\Http\Resources;

use App\Models\Address;
use App\Support\Geo;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin Address */
class AddressResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'label' => $this->label,
            'city' => $this->city,
            'neighborhood' => $this->neighborhood,
            'landmark' => $this->landmark,
            'latitude' => (float) $this->latitude,
            'longitude' => (float) $this->longitude,
            'phone' => $this->phone,
            'whatsapp' => $this->whatsapp,
            'is_default' => $this->is_default,
            'deliverable' => Geo::inDeliveryZone((float) $this->latitude, (float) $this->longitude),
        ];
    }
}
