<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Resources;

use App\Modules\Accounting\Data\LeaseMovementsData;
use App\Modules\Accounting\Support\MoneyPresenter;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property LeaseMovementsData $resource
 */
final class LeaseMovementsResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $compte = $this->resource;

        return [
            'opening_balance' => MoneyPresenter::present($compte->opening),
            'debit' => MoneyPresenter::present($compte->debit),
            'credit' => MoneyPresenter::present($compte->credit),
            'closing_balance' => MoneyPresenter::present($compte->closing),
            'summary' => [
                'as_of' => $compte->asOf,
                'balance' => MoneyPresenter::present($compte->balance),
                'called' => MoneyPresenter::present($compte->called),
                'paid' => MoneyPresenter::present($compte->paid),
                'deposit_held' => MoneyPresenter::present($compte->depositHeld),
                'last_payment_on' => $compte->lastPaymentOn,
            ],
            'lines' => JournalLineResource::collection($compte->page->lines),
        ];
    }

    /**
     * @return array<string, mixed>
     */
    public function with(Request $request): array
    {
        $page = $this->resource->page;

        return ['meta' => [
            'page' => $page->page,
            'per_page' => $page->perPage,
            'total' => $page->total,
            'debit' => MoneyPresenter::present($page->debit),
            'credit' => MoneyPresenter::present($page->credit),
        ]];
    }
}
