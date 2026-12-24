<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Http\Resources\PlanResource;
use App\Modules\Maintenance\Http\Support\PlanPresenter;

final class ShowPlanController
{
    public function __invoke(string $plan, PlanPresenter $presenter): PlanResource
    {
        return $presenter->show($plan);
    }
}
