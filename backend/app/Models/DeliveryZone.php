<?php

namespace App\Models;

use Carbon\CarbonImmutable;
use Carbon\CarbonInterface;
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

    /**
     * Fenêtre d'arrivée d'une commande passée à $at. Pendant les heures de livraison : délais du quartier
     * à partir de maintenant. Après l'heure limite (16 h) ou avant l'ouverture (8 h) : livraison
     * au prochain matin, entre l'ouverture et l'ouverture + délai maximal du quartier.
     *
     * @return array{from: CarbonImmutable, to: CarbonImmutable}
     */
    public static function windowFor(?string $neighborhood, ?CarbonInterface $at = null): array
    {
        $estimate = static::estimateFor($neighborhood);
        $cfg = config('kumpra.delivery');
        $now = CarbonImmutable::instance($at ?? now())->setTimezone($cfg['timezone']);
        $opening = $now->setTime($cfg['opening_hour'], 0);
        $cutoff = $now->setTime($cfg['cutoff_hour'], 0);

        if ($now->greaterThanOrEqualTo($opening) && $now->lessThan($cutoff)) {
            return ['from' => $now->addMinutes($estimate['min'])->utc(), 'to' => $now->addMinutes($estimate['max'])->utc()];
        }

        $start = $now->lessThan($opening) ? $opening : $opening->addDay();

        return ['from' => $start->utc(), 'to' => $start->addMinutes($estimate['max'])->utc()];
    }
}
