<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

use Money\Money;

final readonly class PortfolioDebtData
{
    public function __construct(
        public Money $amount,
        public string $oldestDueDate,
        public int $daysLate,
        public int $installments,
    ) {}
}
