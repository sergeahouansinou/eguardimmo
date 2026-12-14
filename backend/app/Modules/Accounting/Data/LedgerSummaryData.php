<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Data;

use Money\Money;

final readonly class LedgerSummaryData
{
    /**
     * @param  string  $asOf  Y-m-d
     * @param  Money  $tenantDebts  somme des seuls comptes locataires débiteurs
     * @param  ?string  $unmatchedSince  Y-m-d
     */
    public function __construct(
        public string $asOf,
        public Money $tenantDebts,
        public int $debtorAccounts,
        public Money $ownerPayable,
        public Money $trustBank,
        public Money $bank,
        public int $unmatchedCount,
        public ?string $unmatchedSince,
    ) {}
}
