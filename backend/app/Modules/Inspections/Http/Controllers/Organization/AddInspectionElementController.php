<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Http\Controllers\Organization;

use App\Modules\Identity\Models\User;
use App\Modules\Inspections\Actions\AddInspectionElement;
use App\Modules\Inspections\Http\Requests\AddInspectionElementRequest;
use App\Modules\Inspections\Http\Resources\ElementResource;
use App\Modules\Inspections\Queries\Inspections;
use Illuminate\Http\JsonResponse;

final class AddInspectionElementController
{
    public function __invoke(string $inspection, AddInspectionElementRequest $request, Inspections $etats, AddInspectionElement $action): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $resultat = $action->handle($user, $etats->get($inspection), $request->toData());

        return (new ElementResource($resultat['element']))->response()->setStatusCode($resultat['replayed'] ? 200 : 201);
    }
}
