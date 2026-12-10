<?php

use App\Enums\UserRole;
use App\Models\User;
use App\Services\PaymentService;
use App\Support\PhoneNumber;
use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

// Crée ou promeut un administrateur : php artisan kumpra:make-admin +245955123456 "Nom"
Artisan::command('kumpra:make-admin {phone} {name?}', function (string $phone, ?string $name = null) {
    $normalized = PhoneNumber::normalize($phone);

    if (! $normalized) {
        $this->error('Numéro invalide : utilisez un numéro de Guinée-Bissau (ex. 955123456).');

        return 1;
    }

    $user = User::firstOrNew(['phone' => $normalized]);
    $user->fill(['role' => UserRole::Admin, 'is_active' => true]);
    $user->name ??= $name;
    $user->save();

    $this->info("{$normalized} est administrateur. Il se connecte avec son numéro et le code SMS.");
})->purpose('Crée ou promeut un administrateur Kumpra');

// Orange Money impayé après le délai : commande annulée, stock rendu
Artisan::command('kumpra:expire-payments', function (PaymentService $payments) {
    $this->info($payments->expireStale().' paiement(s) expiré(s).');
})->purpose('Annule les commandes Orange Money restées impayées');

Schedule::command('kumpra:expire-payments')->everyFiveMinutes()->withoutOverlapping();

// jetons de connexion expirés (TOKEN_IDLE_DAYS sans utilisation) : effacés chaque nuit
Schedule::command('sanctum:prune-expired --hours=24')->daily();
