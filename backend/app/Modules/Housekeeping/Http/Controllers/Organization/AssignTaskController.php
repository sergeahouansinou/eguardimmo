<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Http\Controllers\Organization;

use App\Modules\Housekeeping\Actions\AssignTask;
use App\Modules\Housekeeping\Http\Requests\AssignTaskRequest;
use App\Modules\Housekeeping\Http\Resources\TaskResource;
use App\Modules\Housekeeping\Queries\Tasks;

final class AssignTaskController
{
    public function __invoke(string $task, AssignTaskRequest $request, Tasks $taches, AssignTask $assigner): TaskResource
    {
        return new TaskResource($taches->view($assigner->handle($taches->get($task), $request->assigneeUserId())));
    }
}
