<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Data;

use App\Modules\Inventory\Enums\MovementKind;
use Carbon\CarbonInterface;

final readonly class MovementViewData
{
    /**
     * @param  array{id: string, name: string, unit: string}  $item
     * @param  array{id: string, name: string}|null  $property
     * @param  array{id: string, name: string}  $actor
     */
    public function __construct(
        public string $id,
        public array $item,
        public MovementKind $kind,
        public int $quantity,
        public int $quantityBefore,
        public int $quantityAfter,
        public ?string $reason,
        public ?string $notes,
        public ?array $property,
        public array $actor,
        public CarbonInterface $createdAt,
    ) {}
}
