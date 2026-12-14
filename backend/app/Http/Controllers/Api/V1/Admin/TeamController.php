<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Models\User;
use App\Support\PhoneNumber;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

/**
 * Équipe d'administration. Tous les admins voient la liste ; seul le compte propriétaire
 * crée un admin (avec un mot de passe provisoire), le désactive ou le réactive.
 */
class TeamController extends Controller
{
    public function index(): AnonymousResourceCollection
    {
        return UserResource::collection(
            User::where('role', UserRole::Admin)->orderByDesc('is_owner')->orderByDesc('is_active')->orderBy('name')->get()
        );
    }

    public function store(Request $request): JsonResponse
    {
        $this->ownerOnly($request);
        $data = $request->validate([
            'name' => ['required', 'string', 'min:2', 'max:80'],
            'phone' => ['required', 'string', 'max:30'],
            'email' => ['nullable', 'email', 'max:120'],
        ]);
        [$phone, $email] = self::newIdentity($data['phone'], $data['email'] ?? null);

        $password = self::temporaryPassword();
        $admin = User::create([
            'name' => $data['name'],
            'phone' => $phone,
            'email' => $email,
            'password' => $password,
            'role' => UserRole::Admin,
            'locale' => app()->getLocale(),
            'is_active' => true,
        ]);

        return (new UserResource($admin->fresh()))->additional(['password' => $password])->response()->setStatusCode(201);
    }

    public function deactivate(Request $request, User $user): UserResource
    {
        $this->ownerOnly($request);
        $this->ensureManageable($request, $user);
        $user->update(['is_active' => false]);
        $user->tokens()->delete();

        return new UserResource($user);
    }

    public function activate(Request $request, User $user): UserResource
    {
        $this->ownerOnly($request);
        $this->ensureManageable($request, $user);
        $user->update(['is_active' => true]);

        return new UserResource($user);
    }

    /** Numéro et e-mail d'un nouveau compte : valides et pas déjà utilisés. */
    public static function newIdentity(string $rawPhone, ?string $rawEmail): array
    {
        $phone = PhoneNumber::normalize($rawPhone) ?? throw ValidationException::withMessages(['phone' => __('auth.phone_invalid')]);
        $email = $rawEmail === null || trim($rawEmail) === '' ? null : Str::lower(trim($rawEmail));

        if (User::where('phone', $phone)->exists()) {
            throw ValidationException::withMessages(['phone' => __('auth.team_phone_taken')]);
        }
        if ($email !== null && User::where('email', $email)->exists()) {
            throw ValidationException::withMessages(['email' => __('auth.email_taken')]);
        }

        return [$phone, $email];
    }

    public static function temporaryPassword(): string
    {
        return Str::lower(Str::password(10, symbols: false));
    }

    private function ownerOnly(Request $request): void
    {
        abort_unless($request->user()->is_owner, 403, __('auth.owner_only'));
    }

    private function ensureManageable(Request $request, User $user): void
    {
        abort_unless($user->role === UserRole::Admin, 404);
        abort_if($user->is_owner || $user->is($request->user()), 403, __('auth.owner_protected'));
    }
}
