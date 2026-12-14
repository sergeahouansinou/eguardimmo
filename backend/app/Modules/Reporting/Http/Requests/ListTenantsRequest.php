<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Requests;

use App\Modules\Leases\Enums\LettingKind;
use App\Modules\Parties\Enums\PartyKind;
use App\Modules\Reporting\Data\TenantFilters;
use App\Modules\Reporting\Queries\Tenancy\TenantList;
use App\Modules\Reporting\Support\ReadsListParameters;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListTenantsRequest extends FormRequest
{
    use ReadsListParameters;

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
            ...$this->listRules(['name', 'email', 'phone', 'property'], TenantList::VIEWS, ['name', 'since', 'unit', 'mandant', 'rent', 'debt', 'paid_on']),
            'kind' => ['nullable', Rule::enum(PartyKind::class)],
            'letting' => ['nullable', Rule::enum(LettingKind::class)],
            'mandant' => ['nullable', 'uuid'],
            'property' => ['nullable', 'uuid'],
            'situation' => ['nullable', Rule::in(TenantList::SITUATIONS)],
            'debt' => ['nullable', Rule::in(TenantList::DEBT_LEVELS)],
            'amount_min' => ['nullable', 'integer', 'min:0'],
            'amount_max' => ['nullable', 'integer', 'min:0'],
            'age' => ['nullable', Rule::in(TenantList::AGES)],
            'follow_up' => ['nullable', Rule::in(TenantList::FOLLOW_UPS)],
            'since_from' => ['nullable', 'date_format:Y-m-d'],
            'since_to' => ['nullable', 'date_format:Y-m-d'],
        ];
    }

    public function filters(): TenantFilters
    {
        $this->validated();

        return new TenantFilters(
            search: $this->text('q'),
            searchIn: $this->text('search_in') ?? 'all',
            kind: $this->text('kind'),
            letting: $this->text('letting'),
            mandantId: $this->text('mandant'),
            propertyId: $this->text('property'),
            situation: $this->text('situation'),
            debtLevel: $this->text('debt'),
            amountMin: $this->number('amount_min'),
            amountMax: $this->number('amount_max'),
            age: $this->text('age'),
            followUp: $this->text('follow_up'),
            sinceFrom: $this->text('since_from'),
            sinceTo: $this->text('since_to'),
            view: $this->text('view') ?? 'all',
            sort: $this->text('sort') ?? 'name',
            descending: $this->text('direction') === 'desc',
            page: $this->page(),
            perPage: $this->perPage(),
        );
    }
}
