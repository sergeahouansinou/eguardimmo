<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Data;

use Money\Money;

final readonly class DebtorsData
{
    /**
     * @param  list<DebtorData>  $debtors
     * @param  array<string, array{outstanding: Money, items: int}>  $buckets
     */
    public function __construct(
        public array $debtors,
        public Money $total,
        public int $items,
        public array $buckets,
        public int $unassignedItems,
        public Money $unassignedOutstanding,
    ) {}
}
