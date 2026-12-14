<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Resources;

use App\Modules\Accounting\Data\SubAccountData;
use App\Modules\Accounting\Data\SubAccountPageData;
use App\Modules\Accounting\Support\MoneyPresenter;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property SubAccountPageData $resource
 */
final class SubAccountPageResource extends JsonResource
{
    /**
     * @return list<array<string, mixed>>
     */
    public function toArray(Request $request): array
    {
        return array_map(fn (SubAccountData $compte): array => [
            'party' => ['id' => $compte->partyId, 'name' => $compte->partyName],
            'balance' => MoneyPresenter::present($compte->balance),
            'lines' => $compte->lines,
        ], $this->resource->accounts);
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
            'balance' => MoneyPresenter::present($this->resource->balance),
        ]];
    }
}
