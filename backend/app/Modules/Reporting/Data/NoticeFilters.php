<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

final readonly class NoticeFilters
{
    public function __construct(
        public ?string $search,
        public string $searchIn,
        public ?string $departureFrom,
        public ?string $departureTo,
        public ?string $mandantId,
        public ?string $propertyId,
        public ?string $leaseId,
        public string $view,
        public string $sort,
        public bool $descending,
        public int $page,
        public int $perPage,
    ) {}
}
