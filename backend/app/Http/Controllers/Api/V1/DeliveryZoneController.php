<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\DeliveryZone;
use Illuminate\Http\JsonResponse;

/** Quartiers desservis et délais (fiche produit, choix de l'adresse, paiement). Réponse légère, cachée par l'app. */
class DeliveryZoneController extends Controller
{
    public function index(): JsonResponse
    {
        $default = config('kumpra.delivery.default_estimate');

        return response()->json([
            'data' => DeliveryZone::where('is_active', true)->orderBy('position')->orderBy('neighborhood')
                ->get(['neighborhood', 'min_minutes', 'max_minutes', 'ride_minutes']),
            'default' => ['min_minutes' => $default['min'], 'max_minutes' => $default['max'], 'ride_minutes' => $default['ride']],
        ]);
    }
}
