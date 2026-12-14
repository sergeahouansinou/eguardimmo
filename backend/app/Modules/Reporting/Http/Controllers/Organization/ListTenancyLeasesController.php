<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Data\LeaseCardData;
use App\Modules\Reporting\Http\Requests\ListTenancyLeasesRequest;
use App\Modules\Reporting\Http\Resources\LeaseCardResource;
use App\Modules\Reporting\Queries\Tenancy\LeaseList;
use App\Modules\Reporting\Support\TenancyShape;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ListTenancyLeasesController
{
    public function __invoke(ListTenancyLeasesRequest $request, LeaseList $liste): JsonResponse
    {
        return TenancyShape::page($liste->of($request->filters(), CarbonImmutable::today()), fn (LeaseCardData $ligne): array => (new LeaseCardResource($ligne))->toArray($request));
    }
}
