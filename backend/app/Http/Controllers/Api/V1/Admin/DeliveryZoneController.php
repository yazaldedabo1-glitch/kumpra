<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\DeliveryZone;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Validation\Rule;

/** Admin : délais de livraison par quartier. */
class DeliveryZoneController extends Controller
{
    public function index(): JsonResponse
    {
        return response()->json([
            'data' => DeliveryZone::orderBy('position')->orderBy('neighborhood')->get(),
            'default' => config('kumpra.delivery.default_estimate'),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $zone = DeliveryZone::create($this->validated($request) + ['position' => (int) DeliveryZone::max('position') + 1]);

        return response()->json(['data' => $zone], 201);
    }

    public function update(Request $request, DeliveryZone $zone): JsonResponse
    {
        $zone->update($this->validated($request, $zone));

        return response()->json(['data' => $zone]);
    }

    public function destroy(DeliveryZone $zone): Response
    {
        $zone->delete();

        return response()->noContent();
    }

    private function validated(Request $request, ?DeliveryZone $zone = null): array
    {
        $required = $zone ? 'sometimes' : 'required';

        return $request->validate([
            'neighborhood' => [$required, 'string', 'min:2', 'max:120', Rule::unique('delivery_zones', 'neighborhood')->ignore($zone?->id)],
            'min_minutes' => [$required, 'integer', 'min:10', 'max:2880'],
            'max_minutes' => [$required, 'integer', 'min:10', 'max:2880', 'gte:min_minutes'],
            'ride_minutes' => ['sometimes', 'integer', 'min:5', 'max:240'],
            'is_active' => ['sometimes', 'boolean'],
        ]);
    }
}
