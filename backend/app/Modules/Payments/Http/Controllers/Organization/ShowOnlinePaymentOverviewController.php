<?php

declare(strict_types=1);

namespace App\Modules\Payments\Http\Controllers\Organization;

use App\Modules\Payments\Http\Requests\OnlinePaymentOverviewRequest;
use App\Modules\Payments\Queries\OnlinePaymentOverview;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowOnlinePaymentOverviewController
{
    public function __invoke(OnlinePaymentOverviewRequest $request, OnlinePaymentOverview $paiements): JsonResponse
    {
        return response()->json($paiements->of([
            'tab' => $request->text('tab') ?? 'all',
            'q' => $request->text('q'),
            'in' => $request->text('in') ?? 'all',
            'from' => $request->text('from'),
            'to' => $request->text('to'),
            'method' => $request->text('method'),
            'state' => $request->text('state'),
            'property' => $request->text('property'),
            'sort' => $request->text('sort') ?? 'date',
            'direction' => $request->text('direction'),
            'page' => $request->pageNumber(),
            'per_page' => $request->perPage(),
        ], CarbonImmutable::today()))->header('Cache-Control', 'no-store, private');
    }
}
