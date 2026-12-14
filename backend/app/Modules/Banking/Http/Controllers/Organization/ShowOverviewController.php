<?php

declare(strict_types=1);

namespace App\Modules\Banking\Http\Controllers\Organization;

use App\Modules\Banking\Http\Requests\ShowOverviewRequest;
use App\Modules\Banking\Http\Resources\BankingOverviewResource;
use App\Modules\Banking\Queries\BankingOverview;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowOverviewController
{
    public function __invoke(ShowOverviewRequest $request, BankingOverview $apercu): JsonResponse
    {
        return (new BankingOverviewResource($apercu->of($request->account(), CarbonImmutable::today())))->response()->header('Cache-Control', 'no-store, private');
    }
}
