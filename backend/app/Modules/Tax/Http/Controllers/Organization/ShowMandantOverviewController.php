<?php

declare(strict_types=1);

namespace App\Modules\Tax\Http\Controllers\Organization;

use App\Modules\Tax\Http\Requests\MandantOverviewRequest;
use App\Modules\Tax\Queries\MandantOverview;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowMandantOverviewController
{
    public function __invoke(MandantOverviewRequest $request, MandantOverview $releves): JsonResponse
    {
        return response()->json($releves->of([
            'year' => $request->number('year'),
            'tab' => $request->text('tab') ?? 'all',
            'q' => $request->text('q'),
            'state' => $request->text('state'),
            'sort' => $request->text('sort') ?? 'mandant',
            'direction' => $request->text('direction'),
            'page' => $request->pageNumber(),
            'per_page' => $request->perPage(),
        ], CarbonImmutable::today()));
    }
}
