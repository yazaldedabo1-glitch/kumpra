<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\AddressResource;
use App\Models\Address;
use App\Support\PhoneNumber;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/** Adresses de livraison : point GPS sur la carte, quartier, point de repère écrit, téléphone. */
class AddressController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        return AddressResource::collection($request->user()->addresses()->orderByDesc('is_default')->latest('id')->get());
    }

    public function store(Request $request): JsonResponse
    {
        $user = $request->user();
        $data = $this->validated($request, creating: true);
        $data['phone'] ??= $user->phone;
        $data['is_default'] = ($data['is_default'] ?? false) || ! $user->addresses()->exists();

        $address = DB::transaction(function () use ($user, $data) {
            if ($data['is_default']) {
                $user->addresses()->update(['is_default' => false]);
            }

            return $user->addresses()->create($data);
        });

        return (new AddressResource($address))->response()->setStatusCode(201);
    }

    public function update(Request $request, Address $address): AddressResource
    {
        $this->authorizeAddress($request, $address);
        $data = $this->validated($request, creating: false);

        DB::transaction(function () use ($request, $address, $data) {
            if ($data['is_default'] ?? false) {
                $request->user()->addresses()->whereKeyNot($address->id)->update(['is_default' => false]);
            }
            $address->update($data);
        });

        return new AddressResource($address);
    }

    public function destroy(Request $request, Address $address): Response
    {
        $this->authorizeAddress($request, $address);
        $address->delete(); // suppression douce : les commandes gardent leur copie de l'adresse

        return response()->noContent();
    }

    private function authorizeAddress(Request $request, Address $address): void
    {
        abort_unless($address->user_id === $request->user()->id, 404);
    }

    private function validated(Request $request, bool $creating): array
    {
        $required = $creating ? 'required' : 'sometimes';

        // limites approximatives de la Guinée-Bissau
        $data = $request->validate([
            'label' => ['nullable', 'string', 'max:50'],
            'neighborhood' => [$required, 'string', 'max:120'],
            'landmark' => [$required, 'string', 'min:5', 'max:500'],
            'latitude' => [$required, 'numeric', 'between:10.8,12.8'],
            'longitude' => [$required, 'numeric', 'between:-16.8,-13.6'],
            'phone' => ['nullable', 'string', 'max:30'],
            'whatsapp' => ['nullable', 'string', 'max:30'],
            'is_default' => ['sometimes', 'boolean'],
        ]);

        foreach (['phone', 'whatsapp'] as $field) {
            if (! empty($data[$field])) {
                $data[$field] = PhoneNumber::normalize($data[$field])
                    ?? throw ValidationException::withMessages([$field => __('auth.phone_invalid')]);
            } else {
                unset($data[$field]);
            }
        }

        return $data;
    }
}
