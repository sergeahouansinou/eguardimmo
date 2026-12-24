<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Data;

use App\Modules\Maintenance\Enums\EquipmentCategory;

final readonly class NewEquipmentData
{
    public function __construct(
        public string $propertyId,
        public ?string $unitId,
        public string $name,
        public ?string $brand,
        public ?string $model,
        public ?string $serialNumber,
        public EquipmentCategory $category,
        public ?string $installedOn,
        public ?string $warrantyEndsOn,
        public ?string $notes,
        public string $idempotencyKey,
    ) {}
}
