<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Data;

use App\Modules\Incidents\Enums\IncidentCondition;
use App\Modules\Incidents\Enums\IncidentPriority;

final readonly class NewIncidentData
{
    public function __construct(
        public string $unitId,
        public string $zone,
        public string $element,
        public ?IncidentCondition $condition,
        public ?string $conditionNote,
        public ?string $inspectionId,
        public ?string $inspectionElementId,
        public IncidentPriority $priority,
        public string $description,
        public ?string $clientId,
    ) {}
}
