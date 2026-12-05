<?php

namespace App\Support;

class Geo
{
    /** Distance en kilomètres entre deux points GPS (formule de haversine). */
    public static function distanceKm(float $lat1, float $lng1, float $lat2, float $lng2): float
    {
        $earth = 6371.0;
        $dLat = deg2rad($lat2 - $lat1);
        $dLng = deg2rad($lng2 - $lng1);
        $a = sin($dLat / 2) ** 2 + cos(deg2rad($lat1)) * cos(deg2rad($lat2)) * sin($dLng / 2) ** 2;

        return $earth * 2 * atan2(sqrt($a), sqrt(1 - $a));
    }

    /** Le point est-il dans la zone de livraison configurée (Bissau pour le MVP) ? */
    public static function inDeliveryZone(float $lat, float $lng): bool
    {
        [$centerLat, $centerLng] = config('kumpra.delivery.zone_center');

        return self::distanceKm($lat, $lng, $centerLat, $centerLng) <= config('kumpra.delivery.zone_radius_km');
    }
}
