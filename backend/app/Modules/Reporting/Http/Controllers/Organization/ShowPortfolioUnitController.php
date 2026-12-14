<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Http\Resources\PortfolioRowResource;
use App\Modules\Reporting\Queries\Portfolio\PortfolioDetail;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class ShowPortfolioUnitController
{
    public function __invoke(Request $request, string $unit, PortfolioDetail $fiche): JsonResponse
    {
        $detail = $fiche->of($unit, CarbonImmutable::today());

        return response()->json(['data' => [
            ...(new PortfolioRowResource($detail->row))->toArray($request),
            'month' => [
                'month' => $detail->month,
                'collected' => PortfolioRowResource::money($detail->collected),
                'last_payment_on' => $detail->lastPaymentOn,
            ],
            'deposit_held' => $detail->depositHeld === null ? null : PortfolioRowResource::money($detail->depositHeld),
            'counts' => $detail->counts,
        ]]);
    }
}
