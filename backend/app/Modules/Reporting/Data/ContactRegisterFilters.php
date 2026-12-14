<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

final readonly class ContactRegisterFilters
{
    public function __construct(
        public ?string $search,
        public string $searchIn,
        public string $scope,
        public string $view,
        public string $status,
        public ?string $categoryId,
        public ?string $propertyId,
        public ?string $profession,
        public string $sort,
        public bool $descending,
        public int $page,
        public int $perPage,
    ) {}
}
