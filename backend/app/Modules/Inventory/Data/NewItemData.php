<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Data;

use App\Modules\Inventory\Enums\ItemCategory;

final readonly class NewItemData
{
    public function __construct(
        public string $name,
        public ItemCategory $category,
        public string $unit,
        public int $quantity,
        public int $minQuantity,
        public ?int $maxQuantity,
        public int $unitCostMinor,
        public ?string $supplierId,
        public ?string $propertyId,
        public ?string $unitId,
        public ?string $location,
        public ?string $barcode,
        public ?string $notes,
    ) {}
}
