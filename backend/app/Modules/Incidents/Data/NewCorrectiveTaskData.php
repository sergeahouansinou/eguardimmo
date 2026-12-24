<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Data;

final readonly class NewCorrectiveTaskData
{
    public function __construct(
        public string $title,
        public string $dueOn,
        public ?string $assigneeUserId,
        public ?int $remindDaysBefore,
        public ?string $clientId,
    ) {}
}
