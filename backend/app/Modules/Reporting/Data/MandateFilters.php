<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

final readonly class MandateFilters
{
    public function __construct(
        public ?string $search,
        public string $searchIn,
        public string $view,
        public ?string $state,
        public ?string $mandantPartyId,
        public ?string $city,
        public ?string $feeKind,
        public ?string $endFrom,
        public ?string $endTo,
        public string $sort,
        public bool $descending,
        public int $page,
        public int $perPage,
    ) {}
}
