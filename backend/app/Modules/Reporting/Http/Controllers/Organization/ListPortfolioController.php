<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Http\Requests\ListPortfolioRequest;
use App\Modules\Reporting\Http\Resources\PortfolioRowResource;
use App\Modules\Reporting\Queries\Portfolio\PortfolioList;
use Carbon\CarbonImmutable;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListPortfolioController
{
    public function __invoke(ListPortfolioRequest $request, PortfolioList $parc): AnonymousResourceCollection
    {
        $page = $parc->of($request->filters(), CarbonImmutable::today());

        return PortfolioRowResource::collection($page->rows)->additional([
            'meta' => $page->meta,
            'counts' => $page->counts,
            'kpis' => $page->kpis,
            'facets' => $page->facets,
        ]);
    }
}
