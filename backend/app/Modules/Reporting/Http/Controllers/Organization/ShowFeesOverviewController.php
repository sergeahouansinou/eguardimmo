<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Http\Requests\FundsFeesRequest;
use App\Modules\Reporting\Queries\Funds\FeesOverview;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowFeesOverviewController
{
    public function __invoke(FundsFeesRequest $request, FeesOverview $honoraires): JsonResponse
    {
        $aujourdhui = CarbonImmutable::today();
        ['from' => $du, 'to' => $au] = $request->period($aujourdhui);

        return response()->json(['data' => $honoraires->of($du, $au, $aujourdhui)]);
    }
}
