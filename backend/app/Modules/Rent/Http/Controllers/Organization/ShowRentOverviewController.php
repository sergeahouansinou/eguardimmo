<?php

declare(strict_types=1);

namespace App\Modules\Rent\Http\Controllers\Organization;

use App\Modules\Rent\Http\Requests\RentOverviewRequest;
use App\Modules\Rent\Queries\RentOverview;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowRentOverviewController
{
    public function __invoke(RentOverviewRequest $request, RentOverview $loyers): JsonResponse
    {
        $today = CarbonImmutable::today();
        $tri = $request->text('sort') ?? 'due_date';

        return response()->json($loyers->of($request->month($today), [
            'tab' => $request->text('tab') ?? 'all',
            'q' => $request->text('q'),
            'in' => $request->text('in') ?? 'all',
            'status' => $request->text('status'),
            'letting_kind' => $request->text('letting_kind'),
            'mandant' => $request->text('mandant'),
            'property' => $request->text('property'),
            'sort' => $tri,
            'direction' => $request->text('direction'),
            'page' => $request->pageNumber(),
            'per_page' => $request->perPage(),
        ], $today))->header('Cache-Control', 'no-store, private');
    }
}
