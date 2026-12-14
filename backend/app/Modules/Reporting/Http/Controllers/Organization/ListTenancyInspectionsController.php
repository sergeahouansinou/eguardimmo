<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Data\InspectionRowData;
use App\Modules\Reporting\Http\Requests\ListTenancyInspectionsRequest;
use App\Modules\Reporting\Http\Resources\InspectionRowResource;
use App\Modules\Reporting\Queries\Tenancy\InspectionList;
use App\Modules\Reporting\Support\TenancyShape;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ListTenancyInspectionsController
{
    public function __invoke(ListTenancyInspectionsRequest $request, InspectionList $liste): JsonResponse
    {
        return TenancyShape::page($liste->of($request->filters(), CarbonImmutable::today()), fn (InspectionRowData $ligne): array => (new InspectionRowResource($ligne))->toArray($request));
    }
}
