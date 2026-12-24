<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Controllers\Organization;

use App\Modules\Planning\Actions\DeleteAssignment;
use App\Modules\Planning\Queries\Assignments;
use Illuminate\Http\Response;

final class DeleteAssignmentController
{
    public function __invoke(string $assignment, Assignments $affectations, DeleteAssignment $supprimer): Response
    {
        $supprimer->handle($affectations->get($assignment));

        return response()->noContent();
    }
}
