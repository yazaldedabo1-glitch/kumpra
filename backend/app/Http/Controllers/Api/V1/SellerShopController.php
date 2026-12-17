<?php

namespace App\Http\Controllers\Api\V1;

use App\Enums\ShopStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\ShopResource;
use App\Models\Shop;
use App\Support\PhoneNumber;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

/** Espace vendeur : demande d'ouverture et gestion de sa boutique. */
class SellerShopController extends Controller
{
    public function show(Request $request): ShopResource
    {
        return new ShopResource($this->ownShop($request)->load(['identity', 'agreement']));
    }

    /** Demande d'ouverture de boutique ; elle reste « pending » jusqu'à la validation par l'admin. */
    public function store(Request $request): JsonResponse
    {
        $user = $request->user();

        abort_if($user->shops()->withTrashed()->exists(), 409, __('shops.already_exists'));

        $data = $this->validated($request, creating: true);

        $shop = $user->shops()->create([
            ...$data,
            'slug' => $this->uniqueSlug($data['name']),
            'phone' => $data['phone'] ?? $user->phone,
            'status' => ShopStatus::Pending,
        ]);

        return (new ShopResource($shop->fresh()))
            ->additional(['message' => __('shops.submitted')])
            ->response()
            ->setStatusCode(201);
    }

    /** Modification ; une boutique refusée repasse en attente de validation. */
    public function update(Request $request): ShopResource
    {
        $shop = $this->ownShop($request);
        $data = $this->validated($request, creating: false);

        if ($shop->status === ShopStatus::Rejected) {
            $data['status'] = ShopStatus::Pending;
            $data['status_reason'] = null;
        }

        $shop->update($data);

        return new ShopResource($shop);
    }

    private function ownShop(Request $request): Shop
    {
        return $request->user()->shops()->first() ?? abort(404, __('shops.not_found'));
    }

    private function validated(Request $request, bool $creating): array
    {
        $required = $creating ? 'required' : 'sometimes';

        $data = $request->validate([
            'name' => [$required, 'string', 'min:2', 'max:120'],
            'description' => ['nullable', 'string', 'max:2000'],
            'phone' => ['nullable', 'string', 'max:30'],
            'whatsapp' => ['nullable', 'string', 'max:30'],
            'neighborhood' => [$required, 'string', 'max:120'],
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

    private function uniqueSlug(string $name): string
    {
        $base = Str::slug($name) ?: 'loja';
        $slug = $base;

        while (Shop::withTrashed()->where('slug', $slug)->exists()) {
            $slug = $base.'-'.Str::lower(Str::random(4));
        }

        return $slug;
    }
}
