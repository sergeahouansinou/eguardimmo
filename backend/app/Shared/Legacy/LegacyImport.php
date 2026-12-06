<?php

declare(strict_types=1);

namespace App\Shared\Legacy;

use Closure;
use Illuminate\Database\ConnectionInterface;
use Illuminate\Database\Query\Builder;
use Illuminate\Support\Facades\DB;

/**
 * Contexte d'une reprise : lecture de l'ancienne base, correspondances et rapport.
 */
final readonly class LegacyImport
{
    public function __construct(
        public string $module,
        private ConnectionInterface $source,
        private LegacyMappings $mappings,
        public LegacyReport $report,
    ) {}

    public function source(string $table): Builder
    {
        return $this->source->table($table);
    }

    public function find(string $sourceTable, int|string $sourceId, string $target): ?string
    {
        return $this->mappings->find($sourceTable, $sourceId, $target);
    }

    /**
     * Écrit la cible une seule fois : la création et sa correspondance sont dans la même transaction.
     * Le rappel renvoie le nouvel identifiant, ou null après avoir signalé un rejet.
     *
     * @param  Closure(): ?string  $create
     */
    public function once(string $sourceTable, int|string $sourceId, string $target, Closure $create): ?string
    {
        $existant = $this->find($sourceTable, $sourceId, $target);

        if ($existant !== null) {
            $this->report->existing($sourceTable, $target);

            return $existant;
        }

        $nouveau = DB::transaction(function () use ($sourceTable, $sourceId, $target, $create): ?string {
            $identifiant = $create();

            if ($identifiant !== null) {
                $this->mappings->remember($this->module, $sourceTable, $sourceId, $target, $identifiant);
            }

            return $identifiant;
        });

        if ($nouveau !== null) {
            $this->report->imported($sourceTable, $target);
        }

        return $nouveau;
    }

    /**
     * Correspondance supplémentaire, à appeler dans le rappel de once().
     */
    public function remember(string $sourceTable, int|string $sourceId, string $target, string $targetId): void
    {
        $this->mappings->remember($this->module, $sourceTable, $sourceId, $target, $targetId);
    }

    public function reject(string $sourceTable, int|string $sourceId, string $target, string $reason): null
    {
        $this->report->rejected($sourceTable, $target, $sourceId, $reason);

        return null;
    }

    public function anomaly(string $sourceTable, int|string $sourceId, string $reason): void
    {
        $this->report->anomaly($sourceTable, $sourceId, $reason);
    }
}
