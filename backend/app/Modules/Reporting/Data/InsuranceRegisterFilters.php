<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

final readonly class InsuranceRegisterFilters
{
    public function __construct(
        public ?string $search,
        public string $searchIn,
        public string $view,
        public ?string $state,
        public ?string $propertyId,
        public ?string $endsFrom,
        public ?string $endsTo,
        public string $sort,
        public bool $descending,
        public int $page,
        public int $perPage,
    ) {}
}
