<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\DeviceToken;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Validation\Rule;

/** Téléphones qui reçoivent les notifications push : l'app envoie son jeton FCM après la connexion. */
class DeviceController extends Controller
{
    public function store(Request $request): Response
    {
        $data = $request->validate([
            'token' => ['required', 'string', 'max:255'],
            'app' => ['nullable', Rule::in(['client', 'courier', 'seller'])],
            'platform' => ['nullable', Rule::in(['android', 'ios', 'web'])],
        ]);

        // un jeton appartient au dernier compte connecté sur ce téléphone
        DeviceToken::updateOrCreate(['token' => $data['token']], [
            'user_id' => $request->user()->id,
            'app' => $data['app'] ?? 'client',
            'platform' => $data['platform'] ?? 'android',
            'last_seen_at' => now(),
        ]);

        return response()->noContent();
    }

    public function destroy(Request $request): Response
    {
        $request->validate(['token' => ['required', 'string', 'max:255']]);
        $request->user()->deviceTokens()->where('token', $request->token)->delete();

        return response()->noContent();
    }
}
