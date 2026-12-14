<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Resources;

use App\Modules\Accounting\Data\LineRowData;
use App\Modules\Accounting\Support\MoneyPresenter;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property LineRowData $resource
 */
final class JournalLineResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $ligne = $this->resource;

        return [
            'id' => $ligne->id,
            'entry_id' => $ligne->entryId,
            'reference' => $ligne->reference,
            'position' => $ligne->position,
            'date' => $ligne->date,
            'journal' => $ligne->journal->value,
            'label' => $ligne->label,
            'account' => ['id' => $ligne->accountId, 'code' => $ligne->accountCode, 'label' => $ligne->accountLabel, 'role' => $ligne->accountRole->value],
            'party' => $ligne->partyId === null ? null : ['id' => $ligne->partyId, 'name' => $ligne->partyName],
            'lease_id' => $ligne->leaseId,
            'unit_id' => $ligne->unitId,
            'debit' => MoneyPresenter::present($ligne->debit),
            'credit' => MoneyPresenter::present($ligne->credit),
            'balance' => $ligne->balance === null ? null : MoneyPresenter::present($ligne->balance),
            'match' => $ligne->matchId === null ? null : ['id' => $ligne->matchId, 'code' => $ligne->matchCode],
            'is_reversal' => $ligne->isReversal,
        ];
    }
}
