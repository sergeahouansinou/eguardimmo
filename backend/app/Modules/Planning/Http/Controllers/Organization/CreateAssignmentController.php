<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Controllers\Organization;

use App\Modules\Identity\Models\User;
use App\Modules\Planning\Actions\CreateAssignment;
use App\Modules\Planning\Http\Requests\CreateAssignmentRequest;
use App\Modules\Planning\Http\Resources\AssignmentResource;
use App\Modules\Planning\Queries\Assignments;
use Illuminate\Http\JsonResponse;

final class CreateAssignmentController
{
    public function __invoke(CreateAssignmentRequest $request, CreateAssignment $creer, Assignments $affectations): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return (new AssignmentResource($affectations->view($creer->handle($user->id, $request->toData()))))->response()->setStatusCode(201);
    }
}
