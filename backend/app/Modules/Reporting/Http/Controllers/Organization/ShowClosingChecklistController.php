<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Accounting\PublicApi\LedgerAggregates;
use App\Modules\Reporting\Http\Requests\MonthRequest;
use App\Modules\Reporting\Queries\Funds\ClosingChecklist;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowClosingChecklistController
{
    public function __invoke(MonthRequest $request, ClosingChecklist $liste, LedgerAggregates $grandLivre): JsonResponse
    {
        $aujourdhui = CarbonImmutable::today();
        $mois = $request->month();
        $courant = $aujourdhui->startOfMonth();
        $ouvert = $grandLivre->firstOpenDay()?->startOfMonth();

        return response()->json(['data' => $liste->of($mois === null ? ($ouvert?->min($courant) ?? $courant) : CarbonImmutable::parse($mois.'-01'), $aujourdhui)]);
    }
}
