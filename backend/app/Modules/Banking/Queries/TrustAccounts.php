<?php

declare(strict_types=1);

namespace App\Modules\Banking\Queries;

use App\Modules\Banking\Data\TrustAccountData;
use App\Modules\Banking\Enums\AccountStatus;
use App\Modules\Banking\Enums\LedgerRole;
use App\Modules\Banking\Enums\ReconciliationStatus;
use App\Modules\Banking\Models\BankReconciliation;
use App\Modules\Banking\Models\OrganizationBankAccount;

final class TrustAccounts
{
    public function current(): ?TrustAccountData
    {
        $compte = OrganizationBankAccount::query()->where('ledger_role', LedgerRole::TrustBank)->where('status', AccountStatus::Active)->orderByDesc('id')->first();

        if ($compte === null) {
            return null;
        }

        $etat = BankReconciliation::query()->where('bank_account_id', $compte->id)->where('status', ReconciliationStatus::Validated)->orderByDesc('as_of')->first();

        return new TrustAccountData($compte->identifier_last4, $compte->bank_name, $etat?->as_of->toDateString(), $etat?->unexplained_difference);
    }
}
