<?php

declare(strict_types=1);

namespace App\Modules\Banking\Data;

use Money\Money;

final readonly class TrustAccountData
{
    /**
     * @param  string|null  $reconciledOn  Y-m-d, date d'arrêté du dernier état validé
     */
    public function __construct(
        public string $last4,
        public ?string $bankName,
        public ?string $reconciledOn,
        public ?Money $unexplainedDifference,
    ) {}
}
