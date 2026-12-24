<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Http\Controllers\Organization;

use App\Modules\Incidents\Actions\ChangeIncidentStatus;
use App\Modules\Incidents\Http\Requests\ChangeIncidentStatusRequest;
use App\Modules\Incidents\Http\Resources\IncidentResource;
use App\Modules\Incidents\Queries\Incidents;

final class ChangeIncidentStatusController
{
    public function __invoke(string $incident, ChangeIncidentStatusRequest $request, ChangeIncidentStatus $changer, Incidents $incidents): IncidentResource
    {
        $modifie = $changer->handle($incidents->get($incident), $request->status(), $request->lockVersion());

        return new IncidentResource($incidents->view($modifie));
    }
}
