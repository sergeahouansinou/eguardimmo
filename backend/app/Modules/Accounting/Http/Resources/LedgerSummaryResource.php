<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Resources;

use App\Modules\Accounting\Data\LedgerSummaryData;
use App\Modules\Accounting\Support\MoneyPresenter;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property LedgerSummaryData $resource
 */
final class LedgerSummaryResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $resume = $this->resource;

        return [
            'as_of' => $resume->asOf,
            'tenant_debts' => ['amount' => MoneyPresenter::present($resume->tenantDebts), 'debtor_accounts' => $resume->debtorAccounts],
            'owner_payable' => MoneyPresenter::present($resume->ownerPayable),
            'trust_bank' => MoneyPresenter::present($resume->trustBank),
            'bank' => MoneyPresenter::present($resume->bank),
            'unmatched' => ['count' => $resume->unmatchedCount, 'since' => $resume->unmatchedSince],
        ];
    }
}
