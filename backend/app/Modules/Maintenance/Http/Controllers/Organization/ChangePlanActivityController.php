<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Actions\SetPlanActivity;
use App\Modules\Maintenance\Http\Resources\PlanResource;
use App\Modules\Maintenance\Http\Support\PlanPresenter;

final class ChangePlanActivityController
{
    public function __invoke(string $plan, string $active, SetPlanActivity $action, PlanPresenter $presenter): PlanResource
    {
        $action->handle($plan, $active === 'active');

        return $presenter->show($plan);
    }
}
