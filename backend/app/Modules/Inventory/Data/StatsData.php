<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Data;

final readonly class StatsData
{
    /**
     * @param  list<array{category: string, count: int}>  $byCategory
     * @param  list<array{item_id: string, name: string, quantity: int}>  $topConsumed
     * @param  list<array{item_id: string, name: string, quantity: int, min_quantity: int}>  $lows
     */
    public function __construct(
        public int $total,
        public int $active,
        public int $low,
        public int $valueMinor,
        public string $currency,
        public array $byCategory,
        public array $topConsumed,
        public array $lows,
    ) {}
}
