<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

use Money\Money;

final readonly class PortfolioRentData
{
    public function __construct(
        public Money $rent,
        public Money $charges,
        public Money $vat,
        public ?Money $deposit,
    ) {}

    public function total(): Money
    {
        return $this->rent->add($this->charges, $this->vat);
    }
}
