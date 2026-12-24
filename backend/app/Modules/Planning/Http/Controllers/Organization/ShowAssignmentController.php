<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Controllers\Organization;

use App\Modules\Planning\Http\Resources\AssignmentResource;
use App\Modules\Planning\Queries\Assignments;

final class ShowAssignmentController
{
    public function __invoke(string $assignment, Assignments $affectations): AssignmentResource
    {
        return new AssignmentResource($affectations->view($affectations->get($assignment)));
    }
}
