<?php

declare(strict_types=1);

namespace App\Modules\Planning\Data;

final readonly class TeamStatsData
{
    public function __construct(
        public int $servicesTotal,
        public int $servicesPublished,
        public int $servicesDraft,
        public int $servicesArchived,
        public int $assignmentsTotal,
        public int $assignmentsInRange,
        public int $collaboratorsActive,
        public int $unavailabilitiesTotal,
        public int $unavailabilitiesPending,
    ) {}
}
