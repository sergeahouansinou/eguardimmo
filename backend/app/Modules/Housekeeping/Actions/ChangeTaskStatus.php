<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Actions;

use App\Modules\Housekeeping\Enums\ErrorCode;
use App\Modules\Housekeeping\Enums\Transition;
use App\Modules\Housekeeping\Models\HousekeepingTask;
use App\Modules\Housekeeping\Models\HousekeepingTaskItem;
use App\Modules\Housekeeping\Support\RoomEffects;
use Illuminate\Support\Facades\DB;

final readonly class ChangeTaskStatus
{
    /**
     * Le statut se relit sous verrou : deux appareils qui agissent en même temps n'appliquent pas deux fois la même étape (409). Terminer
     * coche toute la checklist ; valider l'inspection date et signe la tâche ; rien n'est supprimé.
     */
    public function handle(HousekeepingTask $task, string $userId, Transition $transition): HousekeepingTask
    {
        return DB::transaction(function () use ($task, $userId, $transition): HousekeepingTask {
            $tache = HousekeepingTask::query()->whereKey($task->id)->lockForUpdate()->firstOrFail();

            if (! in_array($tache->status, $transition->allowedFrom(), true)) {
                throw ErrorCode::InvalidTransition->problem();
            }

            $maintenant = now();
            $tache->status = $transition->to();

            match ($transition) {
                Transition::Start => $tache->started_at = $maintenant,
                Transition::Complete => $tache->completed_at = $maintenant,
                Transition::Inspect => $this->inspecter($tache, $userId),
                Transition::Reopen => $tache->completed_at = null,
                Transition::Cancel => null,
            };
            $tache->save();

            if ($transition === Transition::Complete) {
                HousekeepingTaskItem::query()->where('task_id', $tache->id)->whereNull('done_at')->update(['done_at' => $maintenant]);
            }

            RoomEffects::apply($tache, $transition);

            return $tache;
        });
    }

    private function inspecter(HousekeepingTask $tache, string $userId): void
    {
        $tache->inspected_at = now();
        $tache->inspected_by_user_id = $userId;
    }
}
