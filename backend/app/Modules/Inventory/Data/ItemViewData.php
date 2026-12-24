<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Data;

use App\Modules\Inventory\Enums\ItemCategory;
use Carbon\CarbonInterface;

final readonly class ItemViewData
{
    /**
     * @param  array{id: string, name: string}|null  $supplier
     * @param  array{id: string, name: string}|null  $property
     * @param  array{id: string, name: string}|null  $unitRef
     */
    public function __construct(
        public string $id,
        public string $reference,
        public string $name,
        public ItemCategory $category,
        public string $unit,
        public int $quantity,
        public int $minQuantity,
        public ?int $maxQuantity,
        public int $unitCostMinor,
        public string $currency,
        public int $valueMinor,
        public ?array $supplier,
        public ?array $property,
        public ?array $unitRef,
        public ?string $location,
        public ?string $barcode,
        public ?string $notes,
        public bool $active,
        public bool $low,
        public ?CarbonInterface $lastRestockAt,
        public CarbonInterface $createdAt,
    ) {}
}
