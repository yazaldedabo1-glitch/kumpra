<?php

namespace App\Services\Ops;

use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Process;
use RuntimeException;

/**
 * Sauvegarde MySQL compressée (mysqldump | gzip) dans storage/app/backups, en gardant
 * les BACKUP_KEEP_DAYS derniers jours. Le mot de passe passe par MYSQL_PWD, jamais
 * dans la ligne de commande (visible dans la liste des processus).
 */
class DatabaseBackup
{
    public function directory(): string
    {
        return config('kumpra.backup.path') ?: storage_path('app/backups');
    }

    /** @return string chemin du fichier créé */
    public function run(): string
    {
        $db = config('database.connections.'.config('database.default'));
        if (($db['driver'] ?? null) !== 'mysql' && ($db['driver'] ?? null) !== 'mariadb') {
            throw new RuntimeException('Sauvegarde prévue pour MySQL uniquement.');
        }

        File::ensureDirectoryExists($this->directory(), 0700);
        $file = $this->directory().'/kumpra-'.now()->format('Ymd-His').'.sql.gz';

        $command = sprintf(
            'set -o pipefail; %s --single-transaction --quick --no-tablespaces --default-character-set=utf8mb4 -h %s -P %s -u %s %s | gzip > %s',
            escapeshellarg(config('kumpra.backup.mysqldump')),
            escapeshellarg((string) $db['host']),
            escapeshellarg((string) $db['port']),
            escapeshellarg((string) $db['username']),
            escapeshellarg((string) $db['database']),
            escapeshellarg($file),
        );

        $result = Process::env(['MYSQL_PWD' => (string) $db['password']])
            ->timeout(600)
            ->run(['bash', '-c', $command]);

        if ($result->failed()) {
            @unlink($file);
            throw new RuntimeException('mysqldump a échoué : '.trim($result->errorOutput()));
        }
        @chmod($file, 0600);

        return $file;
    }

    /** Efface les sauvegardes plus vieilles que BACKUP_KEEP_DAYS ; renvoie le nombre de fichiers effacés. */
    public function prune(): int
    {
        $limit = now()->subDays((int) config('kumpra.backup.keep_days'))->timestamp;
        $deleted = 0;
        foreach (glob($this->directory().'/kumpra-*.sql.gz') ?: [] as $file) {
            if (filemtime($file) < $limit && @unlink($file)) {
                $deleted++;
            }
        }

        return $deleted;
    }
}
