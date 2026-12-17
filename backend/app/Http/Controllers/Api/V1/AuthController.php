<?php

namespace App\Http\Controllers\Api\V1;

use App\Enums\OrderStatus;
use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Models\User;
use App\Services\OtpService;
use App\Support\PhoneNumber;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    public function __construct(private OtpService $otp) {}

    /** Étape 1 : le client saisit son numéro, on lui envoie un code par SMS. */
    public function requestCode(Request $request): JsonResponse
    {
        $phone = $this->validatedPhone($request);
        $request->validate(['channel' => ['nullable', Rule::in(config('kumpra.otp.channels'))]]);

        $channel = $this->otp->send($phone, app()->getLocale(), $request->input('channel'));

        return response()->json([
            'message' => __('auth.otp_sent_'.$channel),
            'phone' => $phone,
            'channel' => $channel,
            'expires_in' => config('kumpra.otp.ttl_minutes') * 60,
        ], 202);
    }

    /** Étape 2 : le client saisit le code reçu ; on crée le compte au besoin et on renvoie un jeton. */
    public function verifyCode(Request $request): JsonResponse
    {
        $phone = $this->validatedPhone($request);
        $data = $request->validate([
            'code' => ['required', 'digits:'.config('kumpra.otp.length')],
            'device_name' => ['nullable', 'string', 'max:100'],
            'name' => ['nullable', 'string', 'max:255'],
        ]);

        if (! $this->otp->verify($phone, $data['code'])) {
            throw ValidationException::withMessages(['code' => __('auth.otp_invalid')]);
        }

        $user = User::firstOrNew(['phone' => $phone]);
        $isNew = ! $user->exists;

        if (! $user->exists) {
            $user->fill(['name' => $data['name'] ?? null, 'locale' => app()->getLocale()]);
        }

        if (! $user->is_active && ! $isNew) {
            throw ValidationException::withMessages(['phone' => __('auth.account_disabled')]);
        }

        $user->phone_verified_at ??= now();
        $user->save();

        $token = $user->createToken(
            $data['device_name'] ?? 'mobile',
            expiresAt: now()->addDays(config('kumpra.auth.token_idle_days')),
        )->plainTextToken;

        return response()->json([
            'token' => $token,
            'is_new' => $isNew,
            'user' => new UserResource($user->fresh()),
        ], $isNew ? 201 : 200);
    }

    /**
     * Connexion par mot de passe, avec le numéro de téléphone ou l'e-mail (sans SMS).
     * Même réponse que verifyCode. Message d'erreur unique pour ne pas révéler si le compte existe.
     */
    public function login(Request $request): JsonResponse
    {
        $data = $request->validate([
            'login' => ['required', 'string', 'max:120'],
            'password' => ['required', 'string', 'max:200'],
            'device_name' => ['nullable', 'string', 'max:100'],
        ]);
        $login = trim($data['login']);
        $isEmail = str_contains($login, '@');
        $key = 'login:'.sha1(Str::lower($login));
        if (RateLimiter::tooManyAttempts($key, 5)) {
            throw ValidationException::withMessages(['login' => __('auth.login_throttled', ['minutes' => (int) ceil(RateLimiter::availableIn($key) / 60)])]);
        }

        $phone = $isEmail ? null : PhoneNumber::normalize($login);
        $user = $isEmail
            ? User::where('email', Str::lower($login))->first()
            : ($phone ? User::where('phone', $phone)->first() : null);

        if (! $user || ! $user->password || ! Hash::check($data['password'], $user->password)) {
            RateLimiter::hit($key, 15 * 60);
            throw ValidationException::withMessages(['login' => __('auth.login_failed')]);
        }
        if (! $user->is_active) {
            throw ValidationException::withMessages(['login' => __('auth.account_disabled')]);
        }
        RateLimiter::clear($key);

        return $this->tokenResponse($user, $data['device_name'] ?? null, false);
    }

    /** Création d'un compte client avec mot de passe (numéro obligatoire, e-mail facultatif). */
    public function register(Request $request): JsonResponse
    {
        $phone = $this->validatedPhone($request);
        $data = $request->validate([
            'name' => ['required', 'string', 'min:2', 'max:80'],
            'email' => ['nullable', 'email', 'max:120'],
            'password' => ['required', 'string', 'min:8', 'max:200', 'confirmed'],
            'device_name' => ['nullable', 'string', 'max:100'],
        ]);
        $email = isset($data['email']) ? Str::lower(trim($data['email'])) : null;
        // un numéro ou un e-mail déjà connu ne peut pas être repris ici (compte d'un autre, ou créé par l'admin)
        if (User::where('phone', $phone)->exists()) {
            throw ValidationException::withMessages(['phone' => __('auth.phone_taken')]);
        }
        if ($email && User::where('email', $email)->exists()) {
            throw ValidationException::withMessages(['email' => __('auth.email_taken')]);
        }

        $user = User::create([
            'phone' => $phone,
            'email' => $email,
            'name' => $data['name'],
            'password' => $data['password'],
            'locale' => app()->getLocale(),
        ]);

        return $this->tokenResponse($user->fresh(), $data['device_name'] ?? null, true);
    }

    /** Choisir ou changer son mot de passe ; l'ancien est demandé s'il existe. Les autres appareils sont déconnectés. */
    public function updatePassword(Request $request): Response
    {
        $user = $request->user();
        $data = $request->validate([
            'current_password' => [$user->password ? 'required' : 'nullable', 'string', 'max:200'],
            'password' => ['required', 'string', 'min:8', 'max:200', 'confirmed'],
        ]);
        if ($user->password && ! Hash::check($data['current_password'] ?? '', $user->password)) {
            throw ValidationException::withMessages(['current_password' => __('auth.password_wrong')]);
        }
        $user->update(['password' => $data['password']]);
        $current = $user->currentAccessToken();
        $user->tokens()->when($current?->id, fn ($q, $id) => $q->where('id', '!=', $id))->delete();

        return response()->noContent();
    }

    private function tokenResponse(User $user, ?string $device, bool $isNew): JsonResponse
    {
        $token = $user->createToken(
            $device ?? 'mobile',
            expiresAt: now()->addDays(config('kumpra.auth.token_idle_days')),
        )->plainTextToken;

        return response()->json(['token' => $token, 'is_new' => $isNew, 'user' => new UserResource($user)], $isNew ? 201 : 200);
    }

    public function me(Request $request): UserResource
    {
        return new UserResource($request->user());
    }

    /** Le client corrige son nom ou ajoute un e-mail (le téléphone reste l'identifiant). */
    public function update(Request $request): UserResource
    {
        $user = $request->user();
        $data = $request->validate([
            'name' => ['sometimes', 'nullable', 'string', 'min:2', 'max:80'],
            'email' => ['sometimes', 'nullable', 'email', 'max:120', Rule::unique('users', 'email')->ignore($user->id)],
            'locale' => ['sometimes', Rule::in(['pt', 'kea', 'fr'])],
            'notify_favorites' => ['sometimes', 'boolean'],
        ]);
        $user->update($data);

        return new UserResource($user);
    }

    /**
     * Fermeture du compte client (exigée par Google Play) : données personnelles effacées,
     * commandes gardées sans nom ni téléphone pour la comptabilité. Le numéro peut ensuite recréer un compte.
     */
    public function destroy(Request $request): Response
    {
        $user = $request->user();
        if ($user->role !== UserRole::Customer) {
            throw ValidationException::withMessages(['account' => __('auth.close_not_customer')]);
        }
        $open = [OrderStatus::Pending, OrderStatus::Confirmed, OrderStatus::Preparing, OrderStatus::OutForDelivery];
        if ($user->orders()->whereIn('status', $open)->exists()) {
            throw ValidationException::withMessages(['account' => __('auth.close_open_orders')]);
        }

        DB::transaction(function () use ($user) {
            $user->deviceTokens()->delete();
            $user->favoriteProducts()->detach();
            DB::table('product_events')->where('user_id', $user->id)->delete(); // historique des suggestions
            $user->addresses()->delete();
            $user->tokens()->delete();
            $user->update(['name' => null, 'email' => null, 'phone' => 'deleted-'.$user->id, 'phone_verified_at' => null, 'is_active' => false]);
        });

        return response()->noContent();
    }

    public function logout(Request $request): Response
    {
        // le téléphone ne doit plus recevoir les notifications de ce compte
        if (is_string($request->input('device_token'))) {
            $request->user()->deviceTokens()->where('token', $request->input('device_token'))->delete();
        }
        $request->user()->currentAccessToken()->delete();

        return response()->noContent();
    }

    private function validatedPhone(Request $request): string
    {
        $request->validate(['phone' => ['required', 'string', 'max:30']]);

        return PhoneNumber::normalize($request->input('phone'))
            ?? throw ValidationException::withMessages(['phone' => __('auth.phone_invalid')]);
    }
}
