<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Data;

use App\Modules\Incidents\Enums\IncidentCondition;
use App\Modules\Incidents\Enums\IncidentPriority;
use App\Modules\Incidents\Enums\IncidentStatus;
use Carbon\CarbonInterface;

final readonly class IncidentViewData
{
    public function __construct(
        public string $id,
        public IncidentStatus $status,
        public IncidentPriority $priority,
        public string $description,
        public string $zone,
        public string $element,
        public ?IncidentCondition $condition,
        public ?string $conditionNote,
        public ?string $inspectionId,
        public ?string $inspectionElementId,
        public string $unitId,
        public ?UnitSummaryData $unit,
        public ?string $leaseId,
        public ?PersonData $reporter,
        public string $reportedOn,
        public ?string $resolvedOn,
        public int $taskCount,
        public int $lockVersion,
        public ?CarbonInterface $createdAt,
    ) {}
}
