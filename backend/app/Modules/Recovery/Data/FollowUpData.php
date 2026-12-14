<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Data;

use App\Modules\Recovery\Enums\ActType;
use App\Modules\Recovery\Enums\CaseStatus;
use App\Modules\Recovery\Enums\NextStep;

final readonly class FollowUpData
{
    /**
     * @param  string|null  $closedOn  Y-m-d
     * @param  string|null  $lastActOn  Y-m-d
     * @param  string|null  $lastReminderOn  Y-m-d
     */
    public function __construct(
        public ?string $caseId,
        public ?string $caseNumber,
        public ?CaseStatus $caseStatus,
        public ?string $closedOn,
        public bool $procedure,
        public ?ActType $lastActType,
        public ?string $lastActOn,
        public int $reminders,
        public ?string $lastReminderOn,
        public ?NextStep $nextStep,
    ) {}
}
