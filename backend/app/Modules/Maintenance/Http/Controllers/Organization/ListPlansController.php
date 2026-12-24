<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Http\Requests\ListPlansRequest;
use App\Modules\Maintenance\Http\Resources\PlanPageResource;
use App\Modules\Maintenance\Queries\MaintenancePlans;
use Carbon\CarbonImmutable;

final class ListPlansController
{
    public function __invoke(ListPlansRequest $request, MaintenancePlans $plans): PlanPageResource
    {
        $page = $plans->page($request->filters());

        return new PlanPageResource($page, $plans->lookups($page->getCollection()), CarbonImmutable::today());
    }
}
