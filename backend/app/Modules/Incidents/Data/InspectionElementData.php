<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Data;

use App\Modules\Incidents\Enums\IncidentCondition;

final readonly class InspectionElementData
{
    public function __construct(
        public string $id,
        public string $inspectionId,
        public string $unitId,
        public string $zone,
        public string $element,
        public ?IncidentCondition $condition,
    ) {}
}
