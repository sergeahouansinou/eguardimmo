<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Http\Requests\MonthRequest;
use App\Modules\Reporting\Queries\Funds\BatchSummary;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowBatchSummaryController
{
    public function __invoke(string $batch, MonthRequest $request, BatchSummary $lot): JsonResponse
    {
        $mois = $request->month();

        return response()->json(['data' => $lot->of($batch, $mois === null ? null : CarbonImmutable::parse($mois.'-01'), CarbonImmutable::today())]);
    }
}
