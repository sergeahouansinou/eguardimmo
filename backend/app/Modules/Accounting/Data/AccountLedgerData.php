<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Data;

use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\Enums\Side;
use Carbon\CarbonImmutable;
use Money\Money;

final readonly class AccountLedgerData
{
    /**
     * @param  list<LedgerGroupData>  $groups
     */
    public function __construct(
        public string $accountId,
        public string $code,
        public string $label,
        public AccountRole $role,
        public Side $normalSide,
        public CarbonImmutable $from,
        public CarbonImmutable $to,
        public Money $opening,
        public array $groups,
        public Money $debit,
        public Money $credit,
        public Money $closing,
    ) {}
}
