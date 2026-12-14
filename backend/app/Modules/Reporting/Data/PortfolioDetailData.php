<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

use Money\Money;

final readonly class PortfolioDetailData
{
    /**
     * @param  string  $month  Y-m
     * @param  array{payments: int, documents: int, interventions: int}  $counts
     */
    public function __construct(
        public PortfolioRowData $row,
        public string $month,
        public Money $collected,
        public ?Money $depositHeld,
        public ?string $lastPaymentOn,
        public array $counts,
    ) {}
}
