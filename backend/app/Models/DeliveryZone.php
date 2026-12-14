<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/** Délai de livraison d'un quartier de Bissau (réglé par l'admin). */
class DeliveryZone extends Model
{
    protected $fillable = ['neighborhood', 'min_minutes', 'max_minutes', 'ride_minutes', 'position', 'is_active'];

    protected function casts(): array
    {
        return [
            'min_minutes' => 'integer',
            'max_minutes' => 'integer',
            'ride_minutes' => 'integer',
            'position' => 'integer',
            'is_active' => 'boolean',
        ];
    }

    /**
     * Délais du quartier, ou ceux par défaut (config) pour un quartier inconnu ou désactivé.
     *
     * @return array{min: int, max: int, ride: int}
     */
    public static function estimateFor(?string $neighborhood): array
    {
        $zone = $neighborhood ? static::where('is_active', true)->where('neighborhood', $neighborhood)->first() : null;
        $default = config('kumpra.delivery.default_estimate');

        return $zone
            ? ['min' => $zone->min_minutes, 'max' => $zone->max_minutes, 'ride' => $zone->ride_minutes]
            : ['min' => $default['min'], 'max' => $default['max'], 'ride' => $default['ride']];
    }
}
