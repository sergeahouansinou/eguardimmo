<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Http\Support\MandatePieceAccess;
use App\Modules\Reporting\Queries\Agency\MandateOverview;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class ShowMandateOverviewController
{
    public function __invoke(Request $request, string $mandate, MandatePieceAccess $pieces, MandateOverview $fiche): JsonResponse
    {
        return response()->json(['data' => $fiche->of($mandate, CarbonImmutable::today(), $pieces->visibleTo($request))]);
    }
}
