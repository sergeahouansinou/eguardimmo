<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Http\Controllers\Organization;

use App\Modules\Housekeeping\Http\Resources\TaskResource;
use App\Modules\Housekeeping\Queries\Tasks;

final class ShowTaskController
{
    public function __invoke(string $task, Tasks $taches): TaskResource
    {
        return new TaskResource($taches->view($taches->get($task)));
    }
}
