<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Controllers\Organization;

use App\Modules\Planning\Http\Resources\UnavailabilityResource;
use App\Modules\Planning\Queries\Unavailabilities;

final class ShowUnavailabilityController
{
    public function __invoke(string $unavailability, Unavailabilities $indisponibilites): UnavailabilityResource
    {
        return new UnavailabilityResource($indisponibilites->view($indisponibilites->get($unavailability)));
    }
}
