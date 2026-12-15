<?php

namespace App\Support;

/**
 * Battement du planificateur : écrit chaque minute par `schedule:run` (cron du serveur).
 * Un fichier plutôt que le cache : il marche même si Redis est absent ou tombé.
 */
class Heartbeat
{
    public static function path(): string
    {
        return storage_path('framework/scheduler-heartbeat');
    }

    public static function beat(): void
    {
        @file_put_contents(self::path(), (string) now()->timestamp);
    }

    /** Secondes depuis le dernier passage du planificateur ; null s'il n'a jamais tourné. */
    public static function age(): ?int
    {
        $at = @file_get_contents(self::path());

        return $at === false || $at === '' ? null : max(0, now()->timestamp - (int) $at);
    }
}
