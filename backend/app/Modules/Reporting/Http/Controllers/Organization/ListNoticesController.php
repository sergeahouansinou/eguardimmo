<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Data\NoticeRowData;
use App\Modules\Reporting\Http\Requests\ListNoticesRequest;
use App\Modules\Reporting\Http\Resources\NoticeRowResource;
use App\Modules\Reporting\Queries\Tenancy\NoticeList;
use App\Modules\Reporting\Support\TenancyShape;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ListNoticesController
{
    public function __invoke(ListNoticesRequest $request, NoticeList $liste): JsonResponse
    {
        return TenancyShape::page($liste->of($request->filters(), CarbonImmutable::today()), fn (NoticeRowData $ligne): array => (new NoticeRowResource($ligne))->toArray($request));
    }
}
