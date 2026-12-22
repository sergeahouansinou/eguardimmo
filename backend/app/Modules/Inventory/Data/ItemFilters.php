<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Data;

use App\Modules\Inventory\Enums\ItemCategory;

final readonly class ItemFilters
{
    public function __construct(
        public ?string $search,
        public ?ItemCategory $category,
        public bool $low,
        public ?bool $active,
        public int $page,
        public int $perPage,
    ) {}
}
