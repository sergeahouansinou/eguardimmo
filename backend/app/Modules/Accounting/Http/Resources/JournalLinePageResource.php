<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Resources;

use App\Modules\Accounting\Data\LineGroupData;
use App\Modules\Accounting\Data\LinePageData;
use App\Modules\Accounting\Support\MoneyPresenter;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property LinePageData $resource
 */
final class JournalLinePageResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'lines' => JournalLineResource::collection($this->resource->lines),
            'groups' => array_map(fn (LineGroupData $groupe): array => [
                'party' => $groupe->partyId === null ? null : ['id' => $groupe->partyId, 'name' => $groupe->partyName],
                'lines' => $groupe->lines,
                'debit' => MoneyPresenter::present($groupe->debit),
                'credit' => MoneyPresenter::present($groupe->credit),
                'opening_balance' => MoneyPresenter::present($groupe->opening),
                'closing_balance' => MoneyPresenter::present($groupe->closing),
                'lease_ids' => $groupe->leaseIds,
                'unit_ids' => $groupe->unitIds,
            ], $this->resource->groups),
        ];
    }

    /**
     * @return array<string, mixed>
     */
    public function with(Request $request): array
    {
        return ['meta' => [
            'page' => $this->resource->page,
            'per_page' => $this->resource->perPage,
            'total' => $this->resource->total,
            'debit' => MoneyPresenter::present($this->resource->debit),
            'credit' => MoneyPresenter::present($this->resource->credit),
            'journals' => $this->resource->journalCounts,
        ]];
    }
}
