<?php

declare(strict_types=1);

namespace App\Modules\Rent\Data;

use Money\Money;

final readonly class ReceivedAllocationData
{
    /**
     * @param  Money  $rent  part de loyer de l'imputation, au prorata de l'échéance
     * @param  Money  $charges  part de charges de l'imputation, au prorata de l'échéance
     */
    public function __construct(
        public string $installmentId,
        public string $periodStart,
        public string $periodEnd,
        public ?string $unitId,
        public ?string $mandateId,
        public ?string $mandantPartyId,
        public Money $amount,
        public Money $rent,
        public Money $charges,
    ) {}
}
