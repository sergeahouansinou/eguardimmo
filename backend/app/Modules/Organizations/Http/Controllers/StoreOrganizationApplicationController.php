<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers;

use App\Modules\Identity\Models\User;
use App\Modules\Organizations\Actions\SubmitOrganizationApplication;
use App\Modules\Organizations\Http\Requests\SubmitOrganizationApplicationRequest;
use App\Modules\Organizations\Http\Resources\OrganizationApplicationResource;
use Illuminate\Http\JsonResponse;

final class StoreOrganizationApplicationController
{
    public function __invoke(SubmitOrganizationApplicationRequest $request, SubmitOrganizationApplication $deposer): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        $demande = $deposer->handle($user, $request->toData(), $request->applicationFiles());

        return (new OrganizationApplicationResource($demande))->response()->setStatusCode(201);
    }
}
