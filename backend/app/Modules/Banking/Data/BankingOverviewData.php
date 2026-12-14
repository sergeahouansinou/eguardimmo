<?php

declare(strict_types=1);

namespace App\Modules\Banking\Data;

use App\Modules\Banking\Enums\LedgerRole;
use Money\Money;

final readonly class BankingOverviewData
{
    /**
     * @param  ?array{id: string, label: string, bank_name: ?string, last4: string, ledger_role: LedgerRole, currency: string}  $account
     * @param  ?string  $balanceAsOf  Y-m-d, fin du dernier relevé ; aujourd'hui sans relevé
     * @param  ?string  $bankBalanceSource  `statement`, `chained` ou `computed`
     * @param  ?array{id: string, period_from: string, period_to: string, source: string, imported_at: ?string}  $lastStatement
     * @param  ?string  $lastReconciledOn  Y-m-d
     */
    public function __construct(
        public ?array $account,
        public ?string $balanceAsOf,
        public ?Money $bankBalance,
        public ?string $bankBalanceSource,
        public ?Money $bookBalance,
        public ?Money $gap,
        public int $unmatched,
        public int $suggested,
        public int $matched,
        public int $ignored,
        public int $reconciliations,
        public ?array $lastStatement,
        public ?string $lastReconciledOn,
    ) {}
}
