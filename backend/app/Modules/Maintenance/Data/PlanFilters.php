<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Data;

final readonly class PlanFilters
{
    public function __construct(
        public ?bool $active,
        public ?string $equipmentId,
        public ?string $search,
        public ?string $cursor,
        public int $perPage,
    ) {}
}
