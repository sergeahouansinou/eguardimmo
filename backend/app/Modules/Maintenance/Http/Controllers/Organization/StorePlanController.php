<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Actions\CreatePlan;
use App\Modules\Maintenance\Http\Requests\StorePlanRequest;
use App\Modules\Maintenance\Http\Support\PlanPresenter;
use App\Modules\Maintenance\Support\Operators;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class StorePlanController
{
    public function __invoke(StorePlanRequest $request, CreatePlan $creation, PlanPresenter $presenter, Operators $operateurs): JsonResponse
    {
        $resultat = $creation->handle($request->toData(), 'team:'.$operateurs->userId(), CarbonImmutable::today());

        return $presenter->show($resultat['plan']->id)->response()->setStatusCode($resultat['replayed'] ? 200 : 201);
    }
}
