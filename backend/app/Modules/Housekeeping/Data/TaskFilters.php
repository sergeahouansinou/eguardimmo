<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Data;

use App\Modules\Housekeeping\Enums\CleaningType;
use App\Modules\Housekeeping\Enums\Priority;
use App\Modules\Housekeeping\Enums\TaskStatus;

final readonly class TaskFilters
{
    public function __construct(
        public ?TaskStatus $status,
        public ?string $assigneeUserId,
        public ?string $propertyId,
        public ?string $unitId,
        public ?Priority $priority,
        public ?CleaningType $cleaningType,
        public ?string $scheduledFrom,
        public ?string $scheduledTo,
        public ?string $search,
        public int $perPage,
    ) {}
}
