<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Models\User;
use App\Services\OtpService;
use App\Support\PhoneNumber;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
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

        $token = $user->createToken($data['device_name'] ?? 'mobile')->plainTextToken;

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
