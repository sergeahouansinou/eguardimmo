<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Controllers\Organization;

use App\Modules\Identity\Models\User;
use App\Modules\Planning\Actions\CreateUnavailability;
use App\Modules\Planning\Http\Requests\CreateUnavailabilityRequest;
use App\Modules\Planning\Http\Resources\UnavailabilityResource;
use App\Modules\Planning\Queries\Unavailabilities;
use Illuminate\Http\JsonResponse;

final class CreateUnavailabilityController
{
    public function __invoke(CreateUnavailabilityRequest $request, CreateUnavailability $creer, Unavailabilities $indisponibilites): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return (new UnavailabilityResource($indisponibilites->view($creer->handle($user->id, $request->toData()))))->response()->setStatusCode(201);
    }
}
