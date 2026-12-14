<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Http\Requests\CollectionsRequest;
use App\Modules\Reporting\Queries\Collections\CollectionsBoard;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowCollectionsController
{
    public function __invoke(CollectionsRequest $request, CollectionsBoard $encaissements): JsonResponse
    {
        $aujourdhui = CarbonImmutable::today();
        $jour = fn (string $cle): ?CarbonImmutable => $request->text($cle) === null ? null : CarbonImmutable::parse($request->string($cle)->value());
        $methodes = array_values(array_filter($request->array('method'), is_string(...)));

        return response()->json($encaissements->of([
            'from' => $jour('from') ?? $aujourdhui->startOfMonth(),
            'to' => $jour('to') ?? $aujourdhui->endOfMonth()->startOfDay(),
            'compare_from' => $jour('compare_from'),
            'compare_to' => $jour('compare_to'),
            'tab' => $request->text('tab') ?? 'received',
            'q' => $request->text('q'),
            'in' => $request->text('in') ?? 'all',
            'method' => $methodes,
            'mandant' => $request->text('mandant'),
            'property' => $request->text('property'),
            'amount_min' => $request->number('amount_min'),
            'amount_max' => $request->number('amount_max'),
            'sort' => $request->text('sort') ?? 'date',
            'direction' => $request->text('direction'),
            'page' => $request->pageNumber(),
            'per_page' => $request->perPage(),
        ], $aujourdhui));
    }
}
