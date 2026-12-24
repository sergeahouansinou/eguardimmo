<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Http\Controllers\Organization;

use App\Modules\Housekeeping\Http\Requests\ShowStatsRequest;
use App\Modules\Housekeeping\Http\Resources\StatsResource;
use App\Modules\Housekeeping\Queries\Stats;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use Carbon\CarbonImmutable;

final class ShowStatsController
{
    public function __invoke(ShowStatsRequest $request, Stats $bilan, OrganizationDirectory $organisation): StatsResource
    {
        return new StatsResource($bilan->forDay($request->day() ?? CarbonImmutable::now($organisation->timezone())->toDateString()));
    }
}
