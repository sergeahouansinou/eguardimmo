<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

final readonly class TenantFilters
{
    public function __construct(
        public ?string $search,
        public string $searchIn,
        public ?string $kind,
        public ?string $letting,
        public ?string $mandantId,
        public ?string $propertyId,
        public ?string $situation,
        public ?string $debtLevel,
        public ?int $amountMin,
        public ?int $amountMax,
        public ?string $age,
        public ?string $followUp,
        public ?string $sinceFrom,
        public ?string $sinceTo,
        public string $view,
        public string $sort,
        public bool $descending,
        public int $page,
        public int $perPage,
    ) {}
}
