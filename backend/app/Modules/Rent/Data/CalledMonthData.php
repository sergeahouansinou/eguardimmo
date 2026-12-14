<?php

declare(strict_types=1);

namespace App\Modules\Rent\Data;

use Money\Money;

final readonly class CalledMonthData
{
    public function __construct(
        public Money $called,
        public Money $outstanding,
        public int $debtors,
    ) {}
}
