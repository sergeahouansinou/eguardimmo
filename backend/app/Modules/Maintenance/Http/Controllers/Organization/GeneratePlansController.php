<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Actions\GeneratePlanInterventions;
use App\Modules\Maintenance\Http\Requests\GeneratePlansRequest;
use App\Modules\Maintenance\Http\Resources\GeneratedPlansResource;
use Carbon\CarbonImmutable;

final class GeneratePlansController
{
    public function __invoke(GeneratePlansRequest $request, GeneratePlanInterventions $generation): GeneratedPlansResource
    {
        return new GeneratedPlansResource($generation->handle(CarbonImmutable::today(), $request->idempotencyKey()));
    }
}
