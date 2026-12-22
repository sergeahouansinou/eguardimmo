<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Support;

use App\Modules\Maintenance\Http\Resources\PlanResource;
use App\Modules\Maintenance\Queries\MaintenancePlans;
use Carbon\CarbonImmutable;

final readonly class PlanPresenter
{
    public function __construct(private MaintenancePlans $plans) {}

    /**
     * Fiche relue après une écriture : la réponse reflète l'état validé, pas l'objet en mémoire de l'Action.
     */
    public function show(string $id): PlanResource
    {
        $plan = $this->plans->get($id);

        return new PlanResource($plan, $this->plans->lookups([$plan]), CarbonImmutable::today());
    }
}
