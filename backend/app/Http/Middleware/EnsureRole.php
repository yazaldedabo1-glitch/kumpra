<?php

namespace App\Http\Middleware;

use App\Enums\UserRole;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/** Usage : ->middleware('role:admin') ou 'role:seller,admin'. */
class EnsureRole
{
    public function handle(Request $request, Closure $next, string ...$roles): Response
    {
        $user = $request->user();

        abort_unless(
            $user && $user->is_active && in_array($user->role, array_map(UserRole::from(...), $roles), true),
            403,
            __('auth.forbidden'),
        );

        return $next($request);
    }
}
