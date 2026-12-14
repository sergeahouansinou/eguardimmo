<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Http\Requests\MonthRequest;
use App\Modules\Reporting\Queries\Funds\PayoutsOverview;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowPayoutsBoardController
{
    public function __invoke(MonthRequest $request, PayoutsOverview $tableau): JsonResponse
    {
        $aujourdhui = CarbonImmutable::today();
        $mois = $request->month();

        return response()->json(['data' => $tableau->of($mois === null ? $aujourdhui->startOfMonth() : CarbonImmutable::parse($mois.'-01'), $aujourdhui)]);
    }
}
