<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Http\Controllers\Organization;

use App\Modules\Incidents\Http\Requests\ListInspectionElementsRequest;
use App\Modules\Incidents\Http\Resources\InspectionElementResource;
use App\Modules\Incidents\Queries\InspectionElements;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListInspectionElementsController
{
    public function __invoke(ListInspectionElementsRequest $request, InspectionElements $elements): AnonymousResourceCollection
    {
        return InspectionElementResource::collection($elements->list($request->unitId(), $request->limit()));
    }
}
