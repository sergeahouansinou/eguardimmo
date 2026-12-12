<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Http\Controllers\Organization;

use App\Modules\Recovery\Http\Resources\DebtorsResource;
use App\Modules\Recovery\Queries\Debtors;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ListDebtorsController
{
    public function __invoke(Debtors $debiteurs): JsonResponse
    {
        $today = CarbonImmutable::today();

        return (new DebtorsResource($debiteurs->of($today), $today))->response()->header('Cache-Control', 'no-store, private');
    }
}
