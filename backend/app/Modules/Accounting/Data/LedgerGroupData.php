<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Data;

use Money\Money;

final readonly class LedgerGroupData
{
    /**
     * @param  list<LedgerLineData>  $lines
     */
    public function __construct(
        public ?string $partyId,
        public ?string $partyName,
        public Money $opening,
        public array $lines,
        public Money $debit,
        public Money $credit,
        public Money $closing,
    ) {}
}
