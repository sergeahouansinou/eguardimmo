<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Http\Requests;

use App\Modules\Recovery\Data\DebtFilters;
use App\Modules\Recovery\Enums\DebtTab;
use App\Modules\Recovery\Enums\NextStep;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListDebtsRequest extends FormRequest
{
    private const int PER_PAGE = 25;

    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'tab' => ['nullable', Rule::enum(DebtTab::class)],
            'q' => ['nullable', 'string', 'max:100'],
            'in' => ['nullable', Rule::in(['all', 'tenant', 'property', 'mandant'])],
            'age_min' => ['nullable', 'integer', 'min:0', 'max:36500'],
            'age_max' => ['nullable', 'integer', 'min:0', 'max:36500'],
            'amount_min' => ['nullable', 'integer', 'min:0'],
            'amount_max' => ['nullable', 'integer', 'min:0'],
            'property' => ['nullable', 'uuid'],
            'mandant' => ['nullable', 'uuid'],
            'last_reminder' => ['nullable', Rule::in(['never', 'within_7', 'over_7', 'over_30'])],
            'next_step' => ['nullable', Rule::enum(NextStep::class)],
            'sort' => ['nullable', Rule::in(['days_overdue', 'due_date', 'outstanding', 'tenant'])],
            'direction' => ['nullable', Rule::in(['asc', 'desc'])],
            'page' => ['nullable', 'integer', 'min:1', 'max:100000'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ];
    }

    public function filters(): DebtFilters
    {
        $sort = $this->text('sort') ?? 'days_overdue';
        $next = $this->text('next_step');

        return new DebtFilters(
            tab: DebtTab::from($this->text('tab') ?? DebtTab::Current->value),
            term: $this->text('q'),
            termIn: $this->text('in') ?? 'all',
            ageMin: $this->number('age_min'),
            ageMax: $this->number('age_max'),
            amountMin: $this->number('amount_min'),
            amountMax: $this->number('amount_max'),
            propertyId: $this->text('property'),
            mandantPartyId: $this->text('mandant'),
            lastReminder: $this->text('last_reminder'),
            nextStep: $next === null ? null : NextStep::from($next),
            sort: $sort,
            direction: $this->text('direction') ?? ($sort === 'tenant' || $sort === 'due_date' ? 'asc' : 'desc'),
            page: $this->number('page') ?? 1,
            perPage: $this->number('per_page') ?? self::PER_PAGE,
        );
    }

    private function text(string $key): ?string
    {
        return $this->filled($key) ? trim((string) $this->validated($key)) : null;
    }

    private function number(string $key): ?int
    {
        return $this->filled($key) ? (int) $this->validated($key) : null;
    }
}
