<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

/**
 * L'admin donne un mot de passe provisoire à un livreur, un vendeur ou un client (oubli, premier accès) :
 * il est montré une seule fois à l'admin, qui le transmet ; la personne le change ensuite dans son compte.
 */
class UserPasswordController extends Controller
{
    public function __invoke(Request $request, User $user): JsonResponse
    {
        // un admin : seulement par le propriétaire, et jamais le propriétaire lui-même
        if ($user->role === UserRole::Admin) {
            abort_if($user->is_owner || $user->is($request->user()), 403, __('auth.admin_password_self'));
            abort_unless($request->user()->is_owner, 403, __('auth.owner_only'));
        }

        $password = Str::lower(Str::password(10, symbols: false));
        $user->update(['password' => $password, 'is_active' => true]);
        $user->tokens()->delete();

        return response()->json(['password' => $password]);
    }
}
