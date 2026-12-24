<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Data;

use App\Modules\Maintenance\Enums\PlanFrequency;
use App\Modules\Maintenance\Enums\Priority;

final readonly class NewPlanData
{
    /**
     * @param  list<string>  $checklist
     */
    public function __construct(
        public string $equipmentId,
        public string $title,
        public ?string $description,
        public PlanFrequency $frequency,
        public Priority $priority,
        public ?int $estimatedMinutes,
        public ?string $assigneeUserId,
        public array $checklist,
        public ?string $notes,
        public ?string $firstDueOn,
        public string $idempotencyKey,
    ) {}
}
