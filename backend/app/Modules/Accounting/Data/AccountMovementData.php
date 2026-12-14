<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Data;

use Money\Money;

final readonly class AccountMovementData
{
    /**
     * @param  Money  $opening  solde avant la période, sens normal du compte
     * @param  Money  $closing  solde à la fin de la période, sens normal du compte
     */
    public function __construct(
        public Money $opening,
        public Money $debit,
        public Money $credit,
        public Money $closing,
    ) {}
}
