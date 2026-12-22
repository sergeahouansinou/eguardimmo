<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Http\Controllers\Organization;

use App\Modules\Identity\Models\User;
use App\Modules\Incidents\Actions\CreateIncident;
use App\Modules\Incidents\Http\Requests\CreateIncidentRequest;
use App\Modules\Incidents\Http\Resources\IncidentResource;
use App\Modules\Incidents\Queries\Incidents;
use Illuminate\Http\JsonResponse;

final class CreateIncidentController
{
    public function __invoke(CreateIncidentRequest $request, CreateIncident $creer, Incidents $incidents): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $resultat = $creer->handle($user->id, $request->toData());

        return (new IncidentResource($incidents->view($resultat['incident'])))->response()->setStatusCode($resultat['replayed'] ? 200 : 201);
    }
}
