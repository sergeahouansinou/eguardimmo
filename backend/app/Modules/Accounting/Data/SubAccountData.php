<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Data;

use Money\Money;

final readonly class SubAccountData
{
    /**
     * @param  Money  $balance  sens normal du compte
     */
    public function __construct(
        public string $partyId,
        public ?string $partyName,
        public Money $balance,
        public int $lines,
    ) {}
}
