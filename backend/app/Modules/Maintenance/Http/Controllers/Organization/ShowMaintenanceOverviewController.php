<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Http\Resources\MaintenanceOverviewResource;
use App\Modules\Maintenance\Queries\MaintenanceOverview;
use Carbon\CarbonImmutable;

final class ShowMaintenanceOverviewController
{
    public function __invoke(MaintenanceOverview $apercu): MaintenanceOverviewResource
    {
        return new MaintenanceOverviewResource($apercu->of(CarbonImmutable::today()));
    }
}
