<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Requests;

use App\Modules\Reporting\Data\InsuranceRegisterFilters;
use App\Modules\Reporting\Queries\Registers\InsuranceRegister;
use App\Shared\Http\ReadsListWindow;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListInsuranceRegisterRequest extends FormRequest
{
    use ReadsListWindow;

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
            ...$this->windowRules(InsuranceRegister::SORTS),
            'search_in' => ['nullable', Rule::in(InsuranceRegister::SEARCH_FIELDS)],
            'view' => ['nullable', Rule::in(InsuranceRegister::VIEWS)],
            'state' => ['nullable', Rule::in(InsuranceRegister::STATES)],
            'property' => ['nullable', 'uuid'],
            'ends_from' => ['nullable', 'date_format:Y-m-d'],
            'ends_to' => ['nullable', 'date_format:Y-m-d'],
        ];
    }

    public function filters(): InsuranceRegisterFilters
    {
        $this->validated();

        return new InsuranceRegisterFilters(
            search: $this->text('q'),
            searchIn: $this->text('search_in') ?? 'all',
            view: $this->text('view') ?? 'all',
            state: $this->text('state'),
            propertyId: $this->text('property'),
            endsFrom: $this->text('ends_from'),
            endsTo: $this->text('ends_to'),
            sort: $this->text('sort') ?? 'tenant',
            descending: $this->text('direction') === 'desc',
            page: $this->pageNumber(),
            perPage: $this->perPage(),
        );
    }
}
