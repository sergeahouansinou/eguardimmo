<?php

declare(strict_types=1);

namespace App\Modules\Rent\Data;

use Money\Money;

final readonly class OpenInstallmentData
{
    /**
     * @param  Money  $outstanding  reste dû lu au grand livre, strictement positif
     */
    public function __construct(
        public string $installmentId,
        public string $dueDate,
        public string $periodStart,
        public string $periodEnd,
        public Money $outstanding,
        public Money $rent,
        public Money $charges,
        public Money $total,
    ) {}
}
