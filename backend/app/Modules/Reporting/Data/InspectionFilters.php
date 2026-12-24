<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

final readonly class InspectionFilters
{
    public function __construct(
        public ?string $search,
        public string $searchIn,
        public ?string $kind,
        public ?string $dateFrom,
        public ?string $dateTo,
        public ?string $performedBy,
        public ?string $propertyId,
        public ?string $leaseId,
        public ?bool $published,
        public ?string $status,
        public string $view,
        public string $sort,
        public bool $descending,
        public int $page,
        public int $perPage,
    ) {}
}
