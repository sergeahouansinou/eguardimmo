<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Http\Controllers\Organization;

use App\Modules\Recovery\Http\Requests\ListDebtsRequest;
use App\Modules\Recovery\Http\Resources\DebtListResource;
use App\Modules\Recovery\Queries\DebtList;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ListDebtsController
{
    public function __invoke(ListDebtsRequest $request, DebtList $dettes): JsonResponse
    {
        $today = CarbonImmutable::today();

        return (new DebtListResource($dettes->page($request->filters(), $today), $today))->response()->header('Cache-Control', 'no-store, private');
    }
}
