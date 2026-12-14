<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Controllers\Organization;

use App\Modules\Accounting\Http\Requests\ShowLedgerSummaryRequest;
use App\Modules\Accounting\Http\Resources\LedgerSummaryResource;
use App\Modules\Accounting\Queries\LedgerSummary;
use Illuminate\Http\JsonResponse;

final class ShowLedgerSummaryController
{
    public function __invoke(ShowLedgerSummaryRequest $request, LedgerSummary $resume): JsonResponse
    {
        return (new LedgerSummaryResource($resume->of($request->currencyCode(), $request->asOf())))->response()->header('Cache-Control', 'no-store, private');
    }
}
