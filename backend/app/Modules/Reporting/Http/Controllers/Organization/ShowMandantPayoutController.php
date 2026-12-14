<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Http\Requests\MonthRequest;
use App\Modules\Reporting\Queries\Funds\PayoutDetail;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowMandantPayoutController
{
    public function __invoke(string $mandant, MonthRequest $request, PayoutDetail $fiche): JsonResponse
    {
        $aujourdhui = CarbonImmutable::today();
        $mois = $request->month();

        return response()->json(['data' => $fiche->of($mandant, $mois === null ? $aujourdhui->startOfMonth() : CarbonImmutable::parse($mois.'-01'), $aujourdhui)]);
    }
}
