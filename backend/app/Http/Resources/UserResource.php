<?php

namespace App\Http\Resources;

use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin User */
class UserResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'phone' => $this->phone,
            'name' => $this->name,
            'email' => $this->email,
            'role' => $this->role,
            // propriétaire : le compte principal, qui gère les autres admins
            'is_owner' => (bool) $this->is_owner,
            'is_active' => (bool) ($this->is_active ?? true),
            'locale' => $this->locale,
            'notify_favorites' => (bool) ($this->notify_favorites ?? true),
            'phone_verified_at' => $this->phone_verified_at,
            // sans mot de passe (compte créé par code SMS ou par l'admin) : l'app propose d'en choisir un
            'has_password' => $this->password !== null,
            'created_at' => $this->created_at,
        ];
    }
}
