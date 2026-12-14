<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Http\Requests\ListMandantsRequest;
use App\Modules\Reporting\Http\Resources\MandantRowResource;
use App\Modules\Reporting\Queries\Agency\MandantList;
use Carbon\CarbonImmutable;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListMandantsController
{
    public function __invoke(ListMandantsRequest $request, MandantList $mandants): AnonymousResourceCollection
    {
        $page = $mandants->of($request->filters(), CarbonImmutable::today());

        return MandantRowResource::collection($page['rows'])->additional([
            'meta' => $page['meta'],
            'counts' => $page['counts'],
            'kpis' => $page['kpis'],
            'facets' => $page['facets'],
        ]);
    }
}
