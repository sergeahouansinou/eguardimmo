<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Data;

use Money\Money;

final readonly class DebtorData
{
    public function __construct(
        public string $partyId,
        public ?string $name,
        public Money $outstanding,
        public int $items,
        public string $oldestDueDate,
    ) {}
}
