<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Data;

use App\Modules\Housekeeping\Enums\CleaningType;
use App\Modules\Housekeeping\Enums\Priority;
use App\Modules\Housekeeping\Enums\TaskStatus;
use Carbon\CarbonInterface;

final readonly class TaskViewData
{
    /**
     * @param  list<ChecklistItemData>|null  $items  absents de la liste, présents sur la fiche
     */
    public function __construct(
        public string $id,
        public string $reference,
        public TaskStatus $status,
        public CleaningType $cleaningType,
        public Priority $priority,
        public string $scheduledOn,
        public string $propertyId,
        public ?string $propertyName,
        public ?string $propertyCity,
        public ?string $unitId,
        public ?string $unitReference,
        public ?string $assigneeUserId,
        public ?string $assigneeName,
        public ?bool $assigneeActive,
        public ?CarbonInterface $assignedAt,
        public ?CarbonInterface $startedAt,
        public ?CarbonInterface $completedAt,
        public ?CarbonInterface $inspectedAt,
        public ?string $inspectedByUserId,
        public ?string $inspectedByName,
        public ?int $durationMinutes,
        public ?string $notes,
        public int $checklistDone,
        public int $checklistTotal,
        public ?array $items,
        public string $createdByUserId,
    ) {}
}
