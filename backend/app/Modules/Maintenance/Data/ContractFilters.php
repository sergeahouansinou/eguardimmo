<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Data;

use App\Modules\Maintenance\Enums\ContractStatus;

final readonly class ContractFilters
{
    public function __construct(
        public ?ContractStatus $status,
        public ?string $supplierId,
        public ?string $search,
        public ?string $cursor,
        public int $perPage,
    ) {}
}
