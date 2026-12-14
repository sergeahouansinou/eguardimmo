<?php

declare(strict_types=1);

namespace App\Modules\Invoicing\Http\Controllers\Organization;

use App\Modules\Invoicing\Http\Requests\InvoiceOverviewRequest;
use App\Modules\Invoicing\Queries\InvoiceOverview;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowInvoiceOverviewController
{
    public function __invoke(InvoiceOverviewRequest $request, InvoiceOverview $factures): JsonResponse
    {
        return response()->json($factures->of([
            'tab' => $request->text('tab') ?? 'all',
            'q' => $request->text('q'),
            'in' => $request->text('in') ?? 'all',
            'from' => $request->text('from'),
            'to' => $request->text('to'),
            'party' => $request->text('party'),
            'state' => $request->text('state'),
            'amount_min' => $request->number('amount_min'),
            'amount_max' => $request->number('amount_max'),
            'sort' => $request->text('sort') ?? 'issued_on',
            'direction' => $request->text('direction'),
            'page' => $request->pageNumber(),
            'per_page' => $request->perPage(),
        ], CarbonImmutable::today()))->header('Cache-Control', 'no-store, private');
    }
}
