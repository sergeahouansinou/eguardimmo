<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Queries;

use App\Modules\Housekeeping\Data\StatsData;
use App\Modules\Housekeeping\Enums\CleaningType;
use App\Modules\Housekeeping\Enums\TaskStatus;
use App\Modules\Housekeeping\Models\HousekeepingTask;
use Carbon\CarbonImmutable;

final class Stats
{
    /**
     * Bilan des tâches prévues un jour : le taux de complétion compte les tâches terminées ou inspectées sur toutes celles qui ne sont
     * pas annulées ; la durée moyenne ne porte que sur les tâches démarrées puis terminées.
     */
    public function forDay(string $jour): StatsData
    {
        $taches = HousekeepingTask::query()->where('scheduled_on', $jour)->get();
        $parStatut = array_fill_keys(array_map(fn (TaskStatus $s): string => $s->value, TaskStatus::cases()), 0);
        $parType = array_fill_keys(array_map(fn (CleaningType $t): string => $t->value, CleaningType::cases()), 0);
        $durees = [];

        foreach ($taches as $tache) {
            $parStatut[$tache->status->value]++;

            if ($tache->status === TaskStatus::Cancelled) {
                continue;
            }

            $parType[$tache->cleaning_type->value]++;

            if ($tache->status->isDone() && $tache->started_at !== null && $tache->completed_at !== null) {
                $durees[] = max(0, $tache->completed_at->getTimestamp() - $tache->started_at->getTimestamp());
            }
        }

        $faites = $parStatut[TaskStatus::Completed->value] + $parStatut[TaskStatus::Inspected->value];
        $total = array_sum($parStatut) - $parStatut[TaskStatus::Cancelled->value];
        $veille = CarbonImmutable::parse($jour)->subDay()->toDateString();

        return new StatsData(
            $jour,
            $parStatut,
            $parType,
            $total,
            $faites,
            $total === 0 ? 0 : (int) round($faites * 100 / $total),
            $faites - $this->done($veille),
            $durees === [] ? null : (int) round(array_sum($durees) / count($durees) / 60),
        );
    }

    private function done(string $jour): int
    {
        return HousekeepingTask::query()->where('scheduled_on', $jour)->whereIn('status', [TaskStatus::Completed->value, TaskStatus::Inspected->value])->count();
    }
}
