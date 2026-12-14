<?php

declare(strict_types=1);

namespace App\Modules\Charges\Http\Controllers\Organization;

use App\Modules\Charges\Http\Requests\ExpenseOverviewRequest;
use App\Modules\Charges\Queries\ExpenseOverview;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowExpenseOverviewController
{
    public function __invoke(ExpenseOverviewRequest $request, ExpenseOverview $depenses): JsonResponse
    {
        return response()->json($depenses->of([
            'tab' => $request->text('tab') ?? 'all',
            'q' => $request->text('q'),
            'in' => $request->text('in') ?? 'all',
            'from' => $request->text('from'),
            'to' => $request->text('to'),
            'category' => $request->text('category'),
            'property' => $request->text('property'),
            'mandant' => $request->text('mandant'),
            'supplier' => $request->text('supplier'),
            'settlement' => $request->text('settlement'),
            'sort' => $request->text('sort') ?? 'date',
            'direction' => $request->text('direction'),
            'page' => $request->pageNumber(),
            'per_page' => $request->perPage(),
        ], CarbonImmutable::today()));
    }
}
