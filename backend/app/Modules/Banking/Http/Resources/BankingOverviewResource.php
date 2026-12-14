<?php

declare(strict_types=1);

namespace App\Modules\Banking\Http\Resources;

use App\Modules\Banking\Data\BankingOverviewData;
use App\Modules\Banking\Support\MoneyShape;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Money\Money;

/**
 * @property BankingOverviewData $resource
 */
final class BankingOverviewResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $r = $this->resource;
        $montant = fn (?Money $valeur): ?array => $valeur === null ? null : MoneyShape::of($valeur);

        return [
            'account' => $r->account === null ? null : [...$r->account, 'ledger_role' => $r->account['ledger_role']->value],
            'balance_as_of' => $r->balanceAsOf,
            'bank_balance' => $montant($r->bankBalance),
            'bank_balance_source' => $r->bankBalanceSource,
            'book_balance' => $montant($r->bookBalance),
            'gap' => $montant($r->gap),
            'counts' => ['unmatched' => $r->unmatched, 'suggested' => $r->suggested, 'matched' => $r->matched, 'ignored' => $r->ignored, 'reconciliations' => $r->reconciliations],
            'last_statement' => $r->lastStatement,
            'last_reconciled_on' => $r->lastReconciledOn,
        ];
    }
}
