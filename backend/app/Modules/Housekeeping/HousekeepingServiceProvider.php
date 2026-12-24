<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping;

use App\Modules\Housekeeping\Models\HousekeepingTask;
use App\Modules\Housekeeping\Models\HousekeepingTaskItem;
use App\Modules\Housekeeping\Models\RoomState;
use Illuminate\Database\Eloquent\Relations\Relation;
use Illuminate\Support\ServiceProvider;

final class HousekeepingServiceProvider extends ServiceProvider
{
    public function boot(): void
    {
        Relation::enforceMorphMap([
            'housekeeping_task' => HousekeepingTask::class,
            'housekeeping_task_item' => HousekeepingTaskItem::class,
            'housekeeping_room_state' => RoomState::class,
        ]);
    }
}
