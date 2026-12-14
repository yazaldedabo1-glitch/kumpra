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
