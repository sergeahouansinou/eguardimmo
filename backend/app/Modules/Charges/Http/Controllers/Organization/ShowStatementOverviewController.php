<?php

declare(strict_types=1);

namespace App\Modules\Charges\Http\Controllers\Organization;

use App\Modules\Charges\Http\Requests\StatementOverviewRequest;
use App\Modules\Charges\Queries\StatementOverview;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowStatementOverviewController
{
    public function __invoke(StatementOverviewRequest $request, StatementOverview $decomptes): JsonResponse
    {
        return response()->json($decomptes->of([
            'year' => $request->number('year'),
            'tab' => $request->text('tab') ?? 'all',
            'q' => $request->text('q'),
            'in' => $request->text('in') ?? 'all',
            'property' => $request->text('property'),
            'mandant' => $request->text('mandant'),
            'sort' => $request->text('sort') ?? 'unit',
            'direction' => $request->text('direction'),
            'page' => $request->pageNumber(),
            'per_page' => $request->perPage(),
        ], CarbonImmutable::today()));
    }
}
