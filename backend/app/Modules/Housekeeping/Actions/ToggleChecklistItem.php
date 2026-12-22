<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Actions;

use App\Modules\Housekeeping\Enums\ErrorCode;
use App\Modules\Housekeeping\Enums\TaskStatus;
use App\Modules\Housekeeping\Models\HousekeepingTask;
use App\Modules\Housekeeping\Models\HousekeepingTaskItem;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

final readonly class ToggleChecklistItem
{
    public function handle(HousekeepingTask $task, string $itemId, bool $done): HousekeepingTask
    {
        return DB::transaction(function () use ($task, $itemId, $done): HousekeepingTask {
            $tache = HousekeepingTask::query()->whereKey($task->id)->lockForUpdate()->firstOrFail();

            if ($tache->status !== TaskStatus::InProgress) {
                throw ErrorCode::ChecklistLocked->problem();
            }

            $element = (Str::isUuid($itemId) ? HousekeepingTaskItem::query()->where('task_id', $tache->id)->find($itemId) : null)
                ?? throw ErrorCode::ItemNotFound->problem();
            $element->done_at = $done ? ($element->done_at ?? now()) : null;
            $element->save();

            return $tache;
        });
    }
}
