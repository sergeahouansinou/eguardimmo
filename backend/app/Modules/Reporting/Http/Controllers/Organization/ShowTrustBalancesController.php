<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Http\Requests\TrustBalancesRequest;
use App\Modules\Reporting\Queries\Funds\TrustBalances;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowTrustBalancesController
{
    public function __invoke(TrustBalancesRequest $request, TrustBalances $soldes): JsonResponse
    {
        return response()->json(['data' => $soldes->of($request->asOf(CarbonImmutable::today()), $request->group())]);
    }
}
