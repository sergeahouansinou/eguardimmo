<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

final readonly class MandantFilters
{
    public function __construct(
        public ?string $search,
        public string $searchIn,
        public string $view,
        public ?string $type,
        public ?string $mandateState,
        public ?string $endFrom,
        public ?string $endTo,
        public ?string $city,
        public ?bool $withDebt,
        public string $sort,
        public bool $descending,
        public int $page,
        public int $perPage,
    ) {}
}
