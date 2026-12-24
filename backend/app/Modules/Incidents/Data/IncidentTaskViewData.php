<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Data;

final readonly class IncidentTaskViewData
{
    public function __construct(
        public string $id,
        public string $title,
        public string $status,
        public string $dueOn,
        public ?string $doneOn,
        public ?PersonData $assignee,
    ) {}
}
