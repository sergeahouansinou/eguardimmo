<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Queries\InterventionContext;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class ShowInterventionContextController
{
    public function __invoke(Request $request, InterventionContext $contexte): JsonResponse
    {
        $lot = $request->validate(['unit_id' => ['required', 'uuid']]);

        return response()->json(['data' => $contexte->of((string) $lot['unit_id'], CarbonImmutable::today())]);
    }
}
