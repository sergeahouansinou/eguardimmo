<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Data\TenantRowData;
use App\Modules\Reporting\Http\Requests\ListTenantsRequest;
use App\Modules\Reporting\Http\Resources\TenantRowResource;
use App\Modules\Reporting\Queries\Tenancy\TenantList;
use App\Modules\Reporting\Support\TenancyShape;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ListTenantsController
{
    public function __invoke(ListTenantsRequest $request, TenantList $liste): JsonResponse
    {
        return TenancyShape::page($liste->of($request->filters(), CarbonImmutable::today()), fn (TenantRowData $ligne): array => (new TenantRowResource($ligne))->toArray($request));
    }
}
