<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

final readonly class LeaseListFilters
{
    public function __construct(
        public ?string $search,
        public string $searchIn,
        public ?string $letting,
        public ?string $state,
        public ?string $endFrom,
        public ?string $endTo,
        public ?string $mandantId,
        public ?string $tenantId,
        public ?string $propertyId,
        public string $view,
        public string $sort,
        public bool $descending,
        public int $page,
        public int $perPage,
    ) {}
}
