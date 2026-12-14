<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

use App\Modules\Leases\Enums\LettingKind;
use App\Modules\Reporting\Enums\PortfolioSearchField;
use App\Modules\Reporting\Enums\PortfolioSort;
use App\Modules\Reporting\Enums\PortfolioView;

final readonly class PortfolioFilters
{
    public function __construct(
        public ?string $search,
        public PortfolioSearchField $searchIn,
        public ?LettingKind $letting,
        public ?string $unitTypeTermId,
        public ?string $city,
        public ?string $mandantPartyId,
        public ?string $tenantPartyId,
        public ?string $propertyId,
        public ?bool $withDebt,
        public PortfolioView $view,
        public PortfolioSort $sort,
        public bool $descending,
        public int $page,
        public int $perPage,
    ) {}
}
