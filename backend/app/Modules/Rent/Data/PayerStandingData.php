<?php

declare(strict_types=1);

namespace App\Modules\Rent\Data;

use App\Modules\Rent\Enums\PaymentMethod;
use Money\Money;

final readonly class PayerStandingData
{
    /**
     * @param  string|null  $lastPaidOn  Y-m-d
     * @param  string|null  $nextDueOn  Y-m-d
     */
    public function __construct(
        public ?Money $lastAmount,
        public ?string $lastPaidOn,
        public ?PaymentMethod $lastMethod,
        public ?string $nextDueOn,
        public ?Money $nextAmount,
        public int $paidOnTime,
        public int $fallenDue,
        public ?Money $rent,
        public ?Money $charges,
    ) {}
}
