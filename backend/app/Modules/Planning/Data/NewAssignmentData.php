<?php

declare(strict_types=1);

namespace App\Modules\Planning\Data;

final readonly class NewAssignmentData
{
    public function __construct(
        public string $serviceId,
        public string $userId,
        public string $onDate,
        public ?string $notes,
    ) {}
}
