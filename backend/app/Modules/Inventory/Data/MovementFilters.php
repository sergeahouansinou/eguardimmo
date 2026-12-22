<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Data;

use App\Modules\Inventory\Enums\MovementKind;

final readonly class MovementFilters
{
    public function __construct(
        public ?MovementKind $kind,
        public ?string $itemId,
        public int $page,
        public int $perPage,
    ) {}
}
