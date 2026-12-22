<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Data;

final readonly class MaintenanceOverviewData
{
    /**
     * @param  array{total: int, operational: int, needs_maintenance: int, under_repair: int, out_of_service: int}  $equipment
     * @param  array{active: int, inactive: int, overdue: int}  $plans
     * @param  array{this_month: int, average_days: float|null}  $interventions
     */
    public function __construct(
        public array $equipment,
        public array $plans,
        public array $interventions,
    ) {}
}
