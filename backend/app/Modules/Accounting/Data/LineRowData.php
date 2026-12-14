<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Data;

use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\Enums\Journal;
use Money\Money;

final readonly class LineRowData
{
    /**
     * @param  string  $date  Y-m-d
     * @param  ?Money  $balance  solde progressif dans le sens normal du compte ; null hors grand livre
     */
    public function __construct(
        public string $id,
        public string $entryId,
        public string $reference,
        public int $position,
        public string $date,
        public Journal $journal,
        public string $label,
        public string $accountId,
        public string $accountCode,
        public string $accountLabel,
        public AccountRole $accountRole,
        public ?string $partyId,
        public ?string $partyName,
        public ?string $leaseId,
        public ?string $unitId,
        public Money $debit,
        public Money $credit,
        public ?Money $balance,
        public ?string $matchId,
        public ?string $matchCode,
        public bool $isReversal,
    ) {}
}
