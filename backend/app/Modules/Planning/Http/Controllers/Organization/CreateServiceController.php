<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Controllers\Organization;

use App\Modules\Identity\Models\User;
use App\Modules\Planning\Actions\CreateService;
use App\Modules\Planning\Http\Requests\CreateServiceRequest;
use App\Modules\Planning\Http\Resources\ServiceResource;
use App\Modules\Planning\Queries\Services;
use Illuminate\Http\JsonResponse;

final class CreateServiceController
{
    public function __invoke(CreateServiceRequest $request, CreateService $creer, Services $services): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return (new ServiceResource($services->view($creer->handle($user->id, $request->toData()))))->response()->setStatusCode(201);
    }
}
