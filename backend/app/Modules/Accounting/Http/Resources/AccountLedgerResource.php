<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Resources;

use App\Modules\Accounting\Data\AccountLedgerData;
use App\Modules\Accounting\Data\LedgerGroupData;
use App\Modules\Accounting\Data\LedgerLineData;
use App\Modules\Accounting\Support\MoneyPresenter;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property AccountLedgerData $resource
 */
final class AccountLedgerResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'account' => [
                'id' => $this->resource->accountId,
                'code' => $this->resource->code,
                'label' => $this->resource->label,
                'role' => $this->resource->role->value,
                'normal_side' => $this->resource->normalSide->value,
            ],
            'from' => $this->resource->from->format('Y-m-d'),
            'to' => $this->resource->to->format('Y-m-d'),
            'opening_balance' => MoneyPresenter::present($this->resource->opening),
            'groups' => array_map(fn (LedgerGroupData $groupe): array => [
                'party' => $groupe->partyId === null ? null : ['id' => $groupe->partyId, 'name' => $groupe->partyName],
                'opening_balance' => MoneyPresenter::present($groupe->opening),
                'lines' => array_map(fn (LedgerLineData $ligne): array => [
                    'id' => $ligne->lineId,
                    'entry_id' => $ligne->entryId,
                    'reference' => $ligne->reference,
                    'date' => $ligne->date->format('Y-m-d'),
                    'journal' => $ligne->journal->value,
                    'label' => $ligne->label,
                    'debit' => MoneyPresenter::present($ligne->debit),
                    'credit' => MoneyPresenter::present($ligne->credit),
                    'balance' => MoneyPresenter::present($ligne->balance),
                    'match' => $ligne->matchId === null ? null : ['id' => $ligne->matchId, 'code' => $ligne->matchCode],
                ], $groupe->lines),
                'debit' => MoneyPresenter::present($groupe->debit),
                'credit' => MoneyPresenter::present($groupe->credit),
                'closing_balance' => MoneyPresenter::present($groupe->closing),
            ], $this->resource->groups),
            'debit' => MoneyPresenter::present($this->resource->debit),
            'credit' => MoneyPresenter::present($this->resource->credit),
            'closing_balance' => MoneyPresenter::present($this->resource->closing),
        ];
    }
}
