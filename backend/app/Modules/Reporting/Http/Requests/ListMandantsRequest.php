<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Requests;

use App\Modules\Reporting\Data\MandantFilters;
use App\Modules\Reporting\Queries\Agency\MandantList;
use App\Modules\Reporting\Support\AgencyShape;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListMandantsRequest extends FormRequest
{
    public const array MANDATE_STATES = ['active', 'to_renew', 'suspended', 'notice', 'draft', 'ended'];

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
            'q' => ['nullable', 'string', 'max:100'],
            'search_in' => ['nullable', Rule::in(MandantList::SEARCH_FIELDS)],
            'view' => ['nullable', Rule::in(MandantList::VIEWS)],
            'type' => ['nullable', Rule::in(AgencyShape::TYPES)],
            'mandate_state' => ['nullable', Rule::in(self::MANDATE_STATES)],
            'end_from' => ['nullable', 'date_format:Y-m-d'],
            'end_to' => ['nullable', 'date_format:Y-m-d'],
            'city' => ['nullable', 'string', 'max:100'],
            'with_debt' => ['nullable', 'boolean'],
            'sort' => ['nullable', Rule::in(MandantList::SORTS)],
            'direction' => ['nullable', Rule::in(['asc', 'desc'])],
            'page' => ['nullable', 'integer', 'min:1', 'max:10000'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ];
    }

    public function filters(): MandantFilters
    {
        $this->validated();

        return new MandantFilters(
            search: $this->text('q'),
            searchIn: $this->text('search_in') ?? 'all',
            view: $this->text('view') ?? 'all',
            type: $this->text('type'),
            mandateState: $this->text('mandate_state'),
            endFrom: $this->text('end_from'),
            endTo: $this->text('end_to'),
            city: $this->text('city'),
            withDebt: $this->filled('with_debt') ? $this->boolean('with_debt') : null,
            sort: $this->text('sort') ?? 'name',
            descending: $this->text('direction') === 'desc',
            page: $this->filled('page') ? $this->integer('page') : 1,
            perPage: $this->filled('per_page') ? $this->integer('per_page') : 25,
        );
    }

    private function text(string $cle): ?string
    {
        return $this->filled($cle) ? trim((string) $this->string($cle)) : null;
    }
}
