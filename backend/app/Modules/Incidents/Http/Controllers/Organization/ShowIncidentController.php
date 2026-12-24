<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Http\Controllers\Organization;

use App\Modules\Incidents\Http\Resources\IncidentDetailResource;
use App\Modules\Incidents\Queries\Incidents;

final class ShowIncidentController
{
    public function __invoke(string $incident, Incidents $incidents): IncidentDetailResource
    {
        return new IncidentDetailResource($incidents->detail($incidents->get($incident)));
    }
}
