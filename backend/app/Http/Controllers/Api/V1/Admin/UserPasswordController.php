<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Str;

/**
 * L'admin donne un mot de passe provisoire à un livreur, un vendeur ou un client (oubli, premier accès) :
 * il est montré une seule fois à l'admin, qui le transmet ; la personne le change ensuite dans son compte.
 */
class UserPasswordController extends Controller
{
    public function __invoke(User $user): JsonResponse
    {
        abort_if($user->role === UserRole::Admin, 403, __('auth.admin_password_self'));

        $password = Str::lower(Str::password(10, symbols: false));
        $user->update(['password' => $password, 'is_active' => true]);
        $user->tokens()->delete();

        return response()->json(['password' => $password]);
    }
}
