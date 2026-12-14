<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Resources;

use App\Modules\Accounting\Data\AccountMovementData;
use App\Modules\Accounting\Data\AccountSummaryData;
use App\Modules\Accounting\Support\MoneyPresenter;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Money\Money;

/**
 * @property AccountSummaryData $resource
 */
final class AccountResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $mouvements = $this->resource->movements;

        return [
            'id' => $this->resource->id,
            'code' => $this->resource->code,
            'label' => $this->resource->label,
            'role' => $this->resource->role->value,
            'normal_side' => $this->resource->role->normalSide()->value,
            'balances' => array_map(fn (Money $solde): array => MoneyPresenter::present($solde), $this->resource->balances),
            ...($mouvements === null ? [] : ['movements' => array_map(fn (AccountMovementData $mouvement): array => [
                'opening_balance' => MoneyPresenter::present($mouvement->opening),
                'debit' => MoneyPresenter::present($mouvement->debit),
                'credit' => MoneyPresenter::present($mouvement->credit),
                'closing_balance' => MoneyPresenter::present($mouvement->closing),
            ], $mouvements)]),
        ];
    }
}
