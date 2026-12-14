<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

use App\Modules\Listings\Enums\ListingKind;

final readonly class ListingOverviewFilters
{
    public function __construct(
        public ?string $search,
        public string $view,
        public ?ListingKind $kind,
        public ?string $cityId,
        public ?int $priceMin,
        public ?int $priceMax,
        public string $sort,
        public bool $descending,
        public int $page,
        public int $perPage,
    ) {}
}
