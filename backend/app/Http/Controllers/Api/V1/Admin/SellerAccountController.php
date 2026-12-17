<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\ShopStatus;
use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Http\Resources\ShopResource;
use App\Models\Shop;
use App\Models\User;
use App\Services\ShopReviewService;
use App\Support\PhoneNumber;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

/**
 * Pour un vendeur qui ne peut pas s'inscrire seul : l'équipe crée son compte et sa boutique,
 * déjà validée, avec un mot de passe provisoire à lui transmettre.
 */
class SellerAccountController extends Controller
{
    public function __construct(private ShopReviewService $review) {}

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'min:2', 'max:80'],
            'phone' => ['required', 'string', 'max:30'],
            'email' => ['nullable', 'email', 'max:120'],
            'shop_name' => ['required', 'string', 'min:2', 'max:120'],
            'neighborhood' => ['required', 'string', 'max:120'],
            'description' => ['nullable', 'string', 'max:2000'],
            'whatsapp' => ['nullable', 'string', 'max:30'],
        ]);
        [$phone, $email] = TeamController::newIdentity($data['phone'], $data['email'] ?? null);
        $whatsapp = empty($data['whatsapp']) ? null
            : (PhoneNumber::normalize($data['whatsapp']) ?? throw ValidationException::withMessages(['whatsapp' => __('auth.phone_invalid')]));
        $password = TeamController::temporaryPassword();

        $shop = DB::transaction(function () use ($data, $phone, $email, $whatsapp, $password) {
            $seller = User::create([
                'name' => $data['name'],
                'phone' => $phone,
                'email' => $email,
                'password' => $password,
                'role' => UserRole::Seller,
                'locale' => app()->getLocale(),
                'is_active' => true,
            ]);

            return $seller->shops()->create([
                'name' => $data['shop_name'],
                'slug' => $this->uniqueSlug($data['shop_name']),
                'description' => $data['description'] ?? null,
                'phone' => $phone,
                'whatsapp' => $whatsapp,
                'neighborhood' => $data['neighborhood'],
                'status' => ShopStatus::Pending,
            ]);
        });

        $shop = $this->review->approve($shop, $request->user(), requireIdentity: false);

        return (new ShopResource($shop->fresh()->load('owner')))
            ->additional(['password' => $password])
            ->response()
            ->setStatusCode(201);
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
