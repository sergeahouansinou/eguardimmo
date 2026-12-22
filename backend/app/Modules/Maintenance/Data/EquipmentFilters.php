<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Data;

use App\Modules\Maintenance\Enums\EquipmentCategory;
use App\Modules\Maintenance\Enums\EquipmentStatus;

final readonly class EquipmentFilters
{
    public function __construct(
        public ?EquipmentStatus $status,
        public ?EquipmentCategory $category,
        public ?string $search,
        public ?string $cursor,
        public int $perPage,
    ) {}
}
