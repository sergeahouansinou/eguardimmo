<?php

declare(strict_types=1);

namespace App\Modules\OwnerFunds\Data;

use Money\Money;

final readonly class MandantPayoutData
{
    public function __construct(
        public string $id,
        public string $batchId,
        public ?string $batchNumber,
        public string $status,
        public ?string $executionOn,
        public ?string $executedOn,
        public Money $net,
        public Money $feesSettled,
        public ?string $bankLast4,
    ) {}
}
