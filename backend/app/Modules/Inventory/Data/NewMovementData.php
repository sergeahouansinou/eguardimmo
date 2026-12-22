<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Data;

use App\Modules\Inventory\Enums\MovementKind;

final readonly class NewMovementData
{
    public function __construct(
        public string $itemId,
        public MovementKind $kind,
        public int $quantity,
        public ?string $propertyId,
        public ?string $reason,
        public ?string $notes,
    ) {}
}
