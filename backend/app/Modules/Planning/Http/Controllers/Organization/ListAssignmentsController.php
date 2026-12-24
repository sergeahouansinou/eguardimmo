<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Controllers\Organization;

use App\Modules\Planning\Http\Requests\ListAssignmentsRequest;
use App\Modules\Planning\Http\Resources\AssignmentResource;
use App\Modules\Planning\Queries\Assignments;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListAssignmentsController
{
    public function __invoke(ListAssignmentsRequest $request, Assignments $affectations): AnonymousResourceCollection
    {
        $userId = (string) $request->user()?->getAuthIdentifier();

        return AssignmentResource::collection($affectations->window($request->from(), $request->to(), $request->collaborator($userId), $request->serviceId()));
    }
}
