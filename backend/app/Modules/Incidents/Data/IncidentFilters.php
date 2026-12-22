<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Data;

use App\Modules\Incidents\Enums\IncidentPriority;
use App\Modules\Incidents\Enums\IncidentStatus;

final readonly class IncidentFilters
{
    public function __construct(
        public ?IncidentStatus $status,
        public ?IncidentPriority $priority,
        public ?string $unitId,
        public ?string $search,
        public int $perPage,
    ) {}
}
