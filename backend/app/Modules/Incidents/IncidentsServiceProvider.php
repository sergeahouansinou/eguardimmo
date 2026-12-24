<?php

declare(strict_types=1);

namespace App\Modules\Incidents;

use App\Modules\Incidents\Contracts\InspectionElementSource;
use App\Modules\Incidents\Models\Incident;
use App\Modules\Incidents\Models\IncidentTask;
use App\Modules\Incidents\Support\EmptyInspectionElementSource;
use Illuminate\Database\Eloquent\Relations\Relation;
use Illuminate\Support\ServiceProvider;

final class IncidentsServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->bindIf(InspectionElementSource::class, EmptyInspectionElementSource::class);
    }

    public function boot(): void
    {
        Relation::enforceMorphMap([
            'incident' => Incident::class,
            'incident_task' => IncidentTask::class,
        ]);
    }
}
