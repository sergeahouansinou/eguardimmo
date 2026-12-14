<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Controllers\Organization;

use App\Modules\Accounting\Http\Requests\ListLeaseMovementsRequest;
use App\Modules\Accounting\Http\Resources\LeaseMovementsResource;
use App\Modules\Accounting\Queries\LeaseMovements;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ListLeaseMovementsController
{
    public function __invoke(string $lease, ListLeaseMovementsRequest $request, LeaseMovements $compte): JsonResponse
    {
        return (new LeaseMovementsResource($compte->of($request->toData($lease), CarbonImmutable::today())))->response()->header('Cache-Control', 'no-store, private');
    }
}
