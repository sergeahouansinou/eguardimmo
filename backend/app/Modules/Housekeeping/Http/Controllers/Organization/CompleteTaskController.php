<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Http\Controllers\Organization;

use App\Modules\Housekeeping\Actions\ChangeTaskStatus;
use App\Modules\Housekeeping\Enums\Transition;
use App\Modules\Housekeeping\Http\Resources\TaskResource;
use App\Modules\Housekeeping\Queries\Tasks;
use App\Modules\Identity\Models\User;
use Illuminate\Http\Request;

final class CompleteTaskController
{
    public function __invoke(string $task, Request $request, Tasks $taches, ChangeTaskStatus $statut): TaskResource
    {
        /** @var User $user */
        $user = $request->user();

        return new TaskResource($taches->view($statut->handle($taches->get($task), $user->id, Transition::Complete)));
    }
}
