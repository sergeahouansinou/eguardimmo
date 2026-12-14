<?php

declare(strict_types=1);

namespace App\Modules\OwnerFunds\Data;

use Money\Money;

final readonly class TrustControlData
{
    /**
     * @param  string|null  $reconciledOn  Y-m-d, date d'arrêté du dernier rapprochement validé
     */
    public function __construct(
        public string $last4,
        public ?string $bankName,
        public ?string $reconciledOn,
        public ?Money $unexplainedDifference,
    ) {}
}
