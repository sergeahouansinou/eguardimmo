<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Actions\StartIntervention;
use App\Modules\Maintenance\Http\Requests\LockVersionRequest;
use App\Modules\Maintenance\Http\Resources\InterventionResource;
use App\Modules\Maintenance\Http\Support\Presenter;
use Carbon\CarbonImmutable;

final class StartInterventionController
{
    public function __invoke(string $intervention, LockVersionRequest $request, StartIntervention $action, Presenter $presenter): InterventionResource
    {
        $action->handle($intervention, $request->lockVersion(), CarbonImmutable::today());

        return $presenter->show($intervention);
    }
}
