<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Http\Controllers\Organization;

use App\Modules\Recovery\Http\Requests\ShowAgedBalanceRequest;
use App\Modules\Recovery\Http\Resources\AgedBalanceResource;
use App\Modules\Recovery\Queries\AgedBalance;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowAgedBalanceController
{
    public function __invoke(ShowAgedBalanceRequest $request, AgedBalance $balance): JsonResponse
    {
        $today = CarbonImmutable::today();
        $arrete = $request->asOf($today);

        return (new AgedBalanceResource($balance->of($arrete, $arrete->lt($today)), $arrete))->response()->header('Cache-Control', 'no-store, private');
    }
}
