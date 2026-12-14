<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Http\Requests\ListAgencyMandatesRequest;
use App\Modules\Reporting\Http\Resources\MandateRowResource;
use App\Modules\Reporting\Queries\Agency\MandateList;
use Carbon\CarbonImmutable;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListAgencyMandatesController
{
    public function __invoke(ListAgencyMandatesRequest $request, MandateList $mandats): AnonymousResourceCollection
    {
        $page = $mandats->of($request->filters(), CarbonImmutable::today());

        return MandateRowResource::collection($page['rows'])->additional([
            'meta' => $page['meta'],
            'counts' => $page['counts'],
            'kpis' => $page['kpis'],
            'facets' => $page['facets'],
        ]);
    }
}
