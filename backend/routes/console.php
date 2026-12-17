<?php

use App\Enums\UserRole;
use App\Models\User;
use App\Services\Ops\DatabaseBackup;
use App\Services\PaymentService;
use App\Services\Recommendations\Recommender;
use App\Support\Heartbeat;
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

// Sauvegarde de la base : chaque nuit à 3 h (heure de Bissau = UTC), BACKUP_KEEP_DAYS jours gardés
Artisan::command('kumpra:backup-db', function (DatabaseBackup $backup) {
    $file = $backup->run();
    $this->info('Sauvegarde : '.$file.' ('.number_format((is_file($file) ? filesize($file) : 0) / 1024, 0, ',', ' ').' Ko)');
    $this->info($backup->prune().' ancienne(s) sauvegarde(s) effacée(s).');
})->purpose('Sauvegarde compressée de la base MySQL');

Schedule::command('kumpra:backup-db')->dailyAt('03:00')->withoutOverlapping();

// battement lu par /api/v1/health : montre que le cron du serveur fait bien tourner le planificateur
Schedule::call(fn () => Heartbeat::beat())->name('heartbeat')->everyMinute();

// file d'attente : traitée par le cron (pas de processus permanent sur un hébergement mutualisé)
Schedule::command('queue:work --stop-when-empty --max-time=50 --tries=3')->everyMinute()->withoutOverlapping()->when(fn () => config('queue.default') !== 'sync');

// suggestions de produits : apprend les produits proches chaque heure, efface l'historique trop ancien chaque nuit
Artisan::command('kumpra:train-recommendations', function (Recommender $recommender) {
    $this->info($recommender->train().' paire(s) de produits proches apprises.');
})->purpose('Apprend les produits proches à partir des gestes des clients');

Artisan::command('kumpra:prune-events', function (Recommender $recommender) {
    $this->info($recommender->prune().' geste(s) ancien(s) effacé(s).');
})->purpose("Efface l'historique de navigation plus vieux que RECOMMENDATIONS_KEEP_DAYS");

Schedule::command('kumpra:train-recommendations')->hourlyAt(17)->withoutOverlapping();
Schedule::command('kumpra:prune-events')->dailyAt('02:40');
