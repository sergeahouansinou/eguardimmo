<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Http\Controllers\Organization;

use App\Modules\Identity\Models\User;
use App\Modules\Inspections\Actions\CloseInspection;
use App\Modules\Inspections\Http\Requests\CloseInspectionRequest;
use App\Modules\Inspections\Http\Resources\InspectionResource;
use App\Modules\Inspections\Queries\Inspections;

final class CloseInspectionController
{
    public function __invoke(string $inspection, CloseInspectionRequest $request, Inspections $etats, CloseInspection $action): InspectionResource
    {
        /** @var User $user */
        $user = $request->user();
        $action->handle($etats->get($inspection), $user, $request->toData());

        return new InspectionResource($etats->get($inspection));
    }
}
