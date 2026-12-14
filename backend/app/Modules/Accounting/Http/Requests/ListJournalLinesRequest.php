<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Requests;

use App\Modules\Accounting\Data\LineFilters;
use App\Modules\Accounting\Enums\Journal;
use App\Modules\Accounting\Enums\Lettering;
use App\Modules\Accounting\Enums\LineOrder;
use App\Modules\Accounting\Enums\LineSearchField;
use App\Modules\Accounting\Enums\Side;
use App\Modules\Accounting\Support\ReadsLedgerCurrency;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListJournalLinesRequest extends FormRequest
{
    use ReadsLedgerCurrency;

    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'currency' => $this->currencyRules(),
            'order' => ['nullable', Rule::in([LineOrder::Date->value, LineOrder::Party->value])],
            'account' => ['nullable', 'uuid', 'required_if:order,party', 'required_if_accepted:debtors_only'],
            'party' => ['nullable', 'uuid'],
            'lease' => ['nullable', 'uuid'],
            'from' => ['nullable', 'date_format:Y-m-d'],
            'to' => ['nullable', 'date_format:Y-m-d', ...($this->filled('from') ? ['after_or_equal:from'] : [])],
            'journals' => ['nullable', 'array', 'max:10'],
            'journals.*' => [Rule::enum(Journal::class)],
            'lettering' => ['nullable', Rule::enum(Lettering::class)],
            'side' => ['nullable', Rule::enum(Side::class)],
            'amount_min' => ['nullable', 'integer', 'min:0', 'max:100000000000000'],
            'amount_max' => ['nullable', 'integer', 'min:0', 'max:100000000000000'],
            'q' => ['nullable', 'string', 'max:100'],
            'in' => ['nullable', Rule::enum(LineSearchField::class)],
            'debtors_only' => ['nullable', 'boolean'],
            'third_party' => ['nullable', 'boolean'],
            'page' => ['nullable', 'integer', 'min:1', 'max:100000'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ];
    }

    public function toData(): LineFilters
    {
        return new LineFilters(
            currency: $this->currencyCode(),
            order: LineOrder::from($this->texte('order') ?? LineOrder::Date->value),
            accountId: $this->texte('account'),
            partyId: $this->texte('party'),
            leaseId: $this->texte('lease'),
            from: $this->day('from'),
            to: $this->day('to'),
            journals: array_values(array_map(fn (mixed $journal): Journal => Journal::from((string) $journal), (array) $this->validated('journals', []))),
            lettering: Lettering::from($this->texte('lettering') ?? Lettering::All->value),
            side: $this->filled('side') ? Side::from((string) $this->string('side')) : null,
            amountMin: $this->filled('amount_min') ? $this->integer('amount_min') : null,
            amountMax: $this->filled('amount_max') ? $this->integer('amount_max') : null,
            search: $this->texte('q'),
            searchField: LineSearchField::from($this->texte('in') ?? LineSearchField::All->value),
            debtorsOnly: $this->boolean('debtors_only'),
            thirdPartyOnly: $this->boolean('third_party'),
            page: $this->integer('page', 1),
            perPage: $this->integer('per_page', 25),
        );
    }
}
