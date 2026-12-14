<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Http\Requests\ReportsBoardRequest;
use App\Modules\Reporting\Queries\Funds\ReportsBoard;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowReportsBoardController
{
    public function __invoke(ReportsBoardRequest $request, ReportsBoard $tableau): JsonResponse
    {
        $aujourdhui = CarbonImmutable::today();
        ['from' => $du, 'to' => $au] = $request->period($aujourdhui);

        return response()->json(['data' => $tableau->of($du, $au, $aujourdhui)]);
    }
}
