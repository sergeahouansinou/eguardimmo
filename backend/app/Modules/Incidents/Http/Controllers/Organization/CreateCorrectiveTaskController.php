<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Http\Controllers\Organization;

use App\Modules\Identity\Models\User;
use App\Modules\Incidents\Actions\CreateCorrectiveTask;
use App\Modules\Incidents\Http\Requests\CreateCorrectiveTaskRequest;
use App\Modules\Incidents\Http\Resources\IncidentTaskResource;
use App\Modules\Incidents\Queries\Incidents;
use Illuminate\Http\JsonResponse;

final class CreateCorrectiveTaskController
{
    public function __invoke(string $incident, CreateCorrectiveTaskRequest $request, CreateCorrectiveTask $creer, Incidents $incidents): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $resultat = $creer->handle($user->id, $incidents->get($incident), $request->toData());

        return (new IncidentTaskResource($resultat['task']))->response()->setStatusCode($resultat['replayed'] ? 200 : 201);
    }
}
