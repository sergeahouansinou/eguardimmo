<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Http\Controllers\Organization;

use App\Modules\Housekeeping\Actions\ToggleChecklistItem;
use App\Modules\Housekeeping\Http\Requests\ToggleChecklistItemRequest;
use App\Modules\Housekeeping\Http\Resources\TaskResource;
use App\Modules\Housekeeping\Queries\Tasks;

final class ToggleChecklistItemController
{
    public function __invoke(string $task, string $item, ToggleChecklistItemRequest $request, Tasks $taches, ToggleChecklistItem $cocher): TaskResource
    {
        return new TaskResource($taches->view($cocher->handle($taches->get($task), $item, $request->done())));
    }
}
