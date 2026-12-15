<?php

namespace Tests\Feature;

use App\Services\Ops\DatabaseBackup;
use App\Support\Heartbeat;
use Illuminate\Console\Scheduling\Schedule;
use Illuminate\Process\PendingProcess;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Process;
use Tests\TestCase;

class OpsTest extends TestCase
{
    private string $dir;

    protected function setUp(): void
    {
        parent::setUp();
        $this->dir = sys_get_temp_dir().'/kumpra-backups-'.uniqid();
        config(['kumpra.backup.path' => $this->dir]);
        @unlink(Heartbeat::path());
    }

    private function mysql(): void
    {
        config([
            'database.default' => 'mysql',
            'database.connections.mysql' => ['driver' => 'mysql', 'host' => 'db.local', 'port' => 3306, 'database' => 'kumpra', 'username' => 'kumpra', 'password' => 's3cr3t'],
        ]);
    }

    protected function tearDown(): void
    {
        File::deleteDirectory($this->dir);
        @unlink(Heartbeat::path());
        parent::tearDown();
    }

    public function test_backup_runs_mysqldump_without_password_on_command_line_and_prunes_old_files(): void
    {
        $this->mysql();
        Process::fake();
        File::ensureDirectoryExists($this->dir);
        touch($old = $this->dir.'/kumpra-20261101-030000.sql.gz', now()->subDays(20)->timestamp);
        touch($recent = $this->dir.'/kumpra-20261210-030000.sql.gz', now()->subDays(5)->timestamp);

        $this->artisan('kumpra:backup-db')->assertSuccessful()->expectsOutputToContain('1 ancienne(s) sauvegarde(s) effacée(s).');

        Process::assertRan(function (PendingProcess $process) {
            $command = implode(' ', (array) $process->command);

            return str_contains($command, "'mysqldump' --single-transaction")
                && str_contains($command, "-h 'db.local'")
                && str_contains($command, "'kumpra' | gzip > '{$this->dir}/kumpra-")
                && ! str_contains($command, 's3cr3t')
                && $process->environment['MYSQL_PWD'] === 's3cr3t';
        });
        $this->assertFileDoesNotExist($old);
        $this->assertFileExists($recent);
    }

    public function test_failed_backup_reports_error_and_leaves_no_file(): void
    {
        $this->mysql();
        Process::fake(['*' => Process::result(errorOutput: 'Access denied', exitCode: 2)]);

        $this->expectExceptionMessage('mysqldump a échoué : Access denied');
        app(DatabaseBackup::class)->run();
        $this->assertSame([], glob($this->dir.'/*'));
    }

    public function test_backup_heartbeat_and_queue_are_scheduled(): void
    {
        $events = collect(app(Schedule::class)->events());

        $backup = $events->first(fn ($e) => str_contains((string) $e->command, 'kumpra:backup-db'));
        $this->assertNotNull($backup);
        $this->assertSame('0 3 * * *', $backup->expression);
        $this->assertNotNull($events->first(fn ($e) => $e->description === 'heartbeat' && $e->expression === '* * * * *'));
        $this->assertNotNull($events->first(fn ($e) => str_contains((string) $e->command, 'queue:work --stop-when-empty')));
    }

    public function test_health_reports_scheduler_state(): void
    {
        $this->getJson('/api/v1/health')->assertOk()->assertJson(['status' => 'ok', 'database' => 'ok', 'scheduler' => 'never']);

        Heartbeat::beat();
        $this->getJson('/api/v1/health')->assertOk()->assertJson(['scheduler' => 'ok']);

        file_put_contents(Heartbeat::path(), (string) now()->subMinutes(30)->timestamp);
        $this->getJson('/api/v1/health')->assertOk()->assertJson(['scheduler' => 'late']);
    }

    public function test_health_is_503_when_database_is_down(): void
    {
        DB::shouldReceive('select')->andThrow(new \RuntimeException('gone'));

        $this->getJson('/api/v1/health')->assertStatus(503)->assertJson(['status' => 'down', 'database' => 'down']);
    }
}
