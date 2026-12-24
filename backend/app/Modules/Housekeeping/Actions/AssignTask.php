<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Actions;

use App\Modules\Housekeeping\Enums\ErrorCode;
use App\Modules\Housekeeping\Enums\TaskStatus;
use App\Modules\Housekeeping\Models\HousekeepingTask;
use App\Modules\Housekeeping\Support\Assignees;
use Illuminate\Support\Facades\DB;

final readonly class AssignTask
{
    public function __construct(private Assignees $responsables) {}

    /**
     * Un responsable nul retire l'assignation. Seule une tâche en attente ou en cours se réassigne.
     */
    public function handle(HousekeepingTask $task, ?string $assigneeUserId): HousekeepingTask
    {
        $assigneeUserId === null || $this->responsables->assertAssignable($assigneeUserId);

        return DB::transaction(function () use ($task, $assigneeUserId): HousekeepingTask {
            $tache = HousekeepingTask::query()->whereKey($task->id)->lockForUpdate()->firstOrFail();

            if (! in_array($tache->status, [TaskStatus::Pending, TaskStatus::InProgress], true)) {
                throw ErrorCode::TaskClosed->problem();
            }

            $tache->forceFill(['assignee_user_id' => $assigneeUserId, 'assigned_at' => $assigneeUserId === null ? null : now()])->save();

            return $tache;
        });
    }
}
