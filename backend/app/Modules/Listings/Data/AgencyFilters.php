<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

final readonly class AgencyFilters
{
    public function __construct(
        public ?string $query,
        public ?string $zone,
        public int $perPage,
        public ?string $after,
    ) {}
}
