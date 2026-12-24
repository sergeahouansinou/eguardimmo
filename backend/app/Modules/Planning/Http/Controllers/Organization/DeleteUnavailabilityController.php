<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Controllers\Organization;

use App\Modules\Planning\Actions\DeleteUnavailability;
use App\Modules\Planning\Queries\Unavailabilities;
use Illuminate\Http\Response;

final class DeleteUnavailabilityController
{
    public function __invoke(string $unavailability, Unavailabilities $indisponibilites, DeleteUnavailability $supprimer): Response
    {
        $supprimer->handle($indisponibilites->get($unavailability));

        return response()->noContent();
    }
}
