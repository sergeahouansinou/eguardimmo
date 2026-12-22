<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Controllers\Organization;

use App\Modules\Identity\Models\User;
use App\Modules\Planning\Actions\ApproveUnavailability;
use App\Modules\Planning\Http\Resources\UnavailabilityResource;
use App\Modules\Planning\Queries\Unavailabilities;
use Illuminate\Http\Request;

final class ApproveUnavailabilityController
{
    public function __invoke(Request $request, string $unavailability, Unavailabilities $indisponibilites, ApproveUnavailability $approuver): UnavailabilityResource
    {
        /** @var User $user */
        $user = $request->user();

        return new UnavailabilityResource($indisponibilites->view($approuver->handle($indisponibilites->get($unavailability), $user->id)));
    }
}
