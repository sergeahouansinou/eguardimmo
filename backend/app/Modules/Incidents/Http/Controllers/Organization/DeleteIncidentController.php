<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Http\Controllers\Organization;

use App\Modules\Incidents\Actions\DeleteIncident;
use App\Modules\Incidents\Queries\Incidents;
use Illuminate\Http\Response;

final class DeleteIncidentController
{
    public function __invoke(string $incident, DeleteIncident $supprimer, Incidents $incidents): Response
    {
        $supprimer->handle($incidents->get($incident));

        return response()->noContent();
    }
}
