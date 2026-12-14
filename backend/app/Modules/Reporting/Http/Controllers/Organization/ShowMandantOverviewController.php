<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Http\Support\MandatePieceAccess;
use App\Modules\Reporting\Queries\Agency\MandantOverview;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class ShowMandantOverviewController
{
    public function __invoke(Request $request, string $mandant, MandatePieceAccess $pieces, MandantOverview $fiche): JsonResponse
    {
        return response()->json(['data' => $fiche->of($mandant, CarbonImmutable::today(), $pieces->visibleTo($request))]);
    }
}
