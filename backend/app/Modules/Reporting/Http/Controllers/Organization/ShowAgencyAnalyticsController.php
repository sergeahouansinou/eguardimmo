<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Http\Requests\AgencyAnalyticsRequest;
use App\Modules\Reporting\Queries\Agency\AgencyAnalytics;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowAgencyAnalyticsController
{
    public function __invoke(AgencyAnalyticsRequest $request, AgencyAnalytics $analytique): JsonResponse
    {
        return response()->json(['data' => $analytique->of($request->from(), $request->to(), $request->mandant(), $request->property(), CarbonImmutable::today())]);
    }
}
