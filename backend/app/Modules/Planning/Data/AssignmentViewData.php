<?php

declare(strict_types=1);

namespace App\Modules\Planning\Data;

use Carbon\CarbonInterface;

final readonly class AssignmentViewData
{
    public function __construct(
        public string $id,
        public string $onDate,
        public ?string $notes,
        public PersonData $collaborator,
        public PersonData $assignedBy,
        public ServiceViewData $service,
        public ?CarbonInterface $createdAt,
    ) {}
}
