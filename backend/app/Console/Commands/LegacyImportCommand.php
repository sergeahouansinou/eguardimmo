<?php

declare(strict_types=1);

namespace App\Console\Commands;

use App\Shared\Legacy\LegacyImport;
use App\Shared\Legacy\LegacyImportRegistry;
use App\Shared\Legacy\LegacyMappings;
use App\Shared\Legacy\LegacyReport;
use Illuminate\Console\Command;
use Illuminate\Console\ConfirmableTrait;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\Storage;

final class LegacyImportCommand extends Command
{
    use ConfirmableTrait;

    protected $signature = 'legacy:import
        {module=all : Module à reprendre, ou « all » pour tous les modules obligatoires, dans l\'ordre}
        {--force : Exécuter en production sans confirmation}';

    protected $description = 'Reprend les données de l\'ancienne application (ADR 0009), sans doublon à la relance';

    public function handle(LegacyImportRegistry $registre, LegacyMappings $correspondances): int
    {
        if (! $this->confirmToProceed()) {
            return self::FAILURE;
        }

        $demande = $this->argument('module');
        $modules = $demande === 'all' ? $registre->modules(withOptional: false) : [$demande];
        $inconnus = array_diff($modules, $registre->modules());

        if ($inconnus !== []) {
            $this->error('Module sans reprise : '.implode(', ', $inconnus).'. Disponibles : '.implode(', ', $registre->modules()).'.');

            return self::FAILURE;
        }

        $source = DB::connection('legacy');

        if ($source->getDatabaseName() === '') {
            $this->error('LEGACY_DB_DATABASE n\'est pas renseignée.');

            return self::FAILURE;
        }

        if ($this->memeBaseQueLaCible()) {
            $this->error('L\'ancienne base et la nouvelle base sont la même : reprise refusée.');

            return self::FAILURE;
        }

        if (! Schema::hasTable('legacy_mappings')) {
            $this->error('La table legacy_mappings est absente : lancez « php artisan migrate ».');

            return self::FAILURE;
        }

        $rapport = new LegacyReport;

        try {
            foreach ($modules as $module) {
                $this->info("Reprise : {$module}");
                $registre->run($module, new LegacyImport($module, $source, $correspondances, $rapport));
            }
        } finally {
            $this->afficher($rapport);
        }

        return self::SUCCESS;
    }

    private function memeBaseQueLaCible(): bool
    {
        $source = DB::connection('legacy');
        $cible = DB::connection();

        // Le même serveur se désigne par « localhost », une adresse ou un socket : c'est à lui qu'on demande qui il est.
        if (in_array($source->getDriverName(), ['mysql', 'mariadb'], true) && $source->getDriverName() === $cible->getDriverName()) {
            $identite = 'select @@hostname as machine, @@port as port, @@datadir as dossier, database() as base';

            return (array) $source->selectOne($identite) === (array) $cible->selectOne($identite);
        }

        // Deux bases SQLite en mémoire portent le même nom sans être la même base.
        return $source->getDatabaseName() !== ':memory:'
            && $source->getDatabaseName() === $cible->getDatabaseName()
            && $source->getConfig('host') === $cible->getConfig('host')
            && (string) $source->getConfig('port') === (string) $cible->getConfig('port');
    }

    private function afficher(LegacyReport $rapport): void
    {
        $this->table(
            ['Reprise', 'Importés', 'Déjà repris', 'Rejetés'],
            array_map(
                fn (string $cle, array $compte): array => [$cle, $compte['imported'], $compte['existing'], $compte['rejected']],
                array_keys($rapport->counts()),
                array_values($rapport->counts()),
            ),
        );

        $signalements = [];

        foreach (['Rejet' => $rapport->rejections(), 'Anomalie' => $rapport->anomalies()] as $nature => $tables) {
            foreach ($tables as $table => $motifs) {
                foreach ($motifs as $motif => $identifiants) {
                    $signalements[] = [$nature, $table, $motif, count($identifiants)];
                }
            }
        }

        if ($signalements !== []) {
            $this->table(['Nature', 'Table d\'origine', 'Motif', 'Lignes'], $signalements);
        }

        $chemin = 'legacy-reports/'.now()->format('Ymd-His-u').'.json';
        Storage::disk('local')->put($chemin, json_encode($rapport->toArray(), JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR), 'private');
        $this->info('Rapport détaillé : '.Storage::disk('local')->path($chemin));
    }
}
