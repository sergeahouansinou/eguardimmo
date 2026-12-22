<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Actions;

use App\Modules\Housekeeping\Enums\TaskStatus;
use App\Modules\Housekeeping\Models\HousekeepingTask;
use App\Modules\Housekeeping\Support\Assignees;
use App\Modules\Housekeeping\Support\AutoAssignment;
use App\Modules\Organizations\Data\TeamMemberData;
use Illuminate\Support\Facades\DB;

final readonly class AutoAssignTasks
{
    public const int MAX = 500;

    public function __construct(private Assignees $responsables) {}

    /**
     * Répartit les tâches en attente sans responsable entre les membres éligibles ; rend le nombre de tâches assignées.
     */
    public function handle(): int
    {
        $membres = array_map(fn (TeamMemberData $m): string => $m->userId, $this->responsables->assignable());

        if ($membres === []) {
            return 0;
        }

        return DB::transaction(function () use ($membres): int {
            $libres = HousekeepingTask::query()
                ->where('status', TaskStatus::Pending->value)->whereNull('assignee_user_id')
                ->orderBy('scheduled_on')->orderBy('id')->limit(self::MAX)->lockForUpdate()->get()
                ->sortBy([['scheduled_on', 'asc'], fn (HousekeepingTask $a, HousekeepingTask $b): int => $b->priority->rank() <=> $a->priority->rank()])
                ->values()->all();
            $libres = array_values($libres);

            if ($libres === []) {
                return 0;
            }

            $enCours = HousekeepingTask::query()->whereIn('status', [TaskStatus::Pending->value, TaskStatus::InProgress->value])->whereNotNull('assignee_user_id')->get()->values()->all();
            $enCours = array_values($enCours);
            $choix = AutoAssignment::plan($libres, $membres, $enCours);

            foreach ($libres as $tache) {
                $tache->forceFill(['assignee_user_id' => $choix[$tache->id], 'assigned_at' => now()])->save();
            }

            return count($libres);
        });
    }
}
