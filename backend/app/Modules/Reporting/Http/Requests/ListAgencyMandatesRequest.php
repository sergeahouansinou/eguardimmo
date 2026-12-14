<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Requests;

use App\Modules\Mandates\Enums\FeeKind;
use App\Modules\Reporting\Data\MandateFilters;
use App\Modules\Reporting\Queries\Agency\MandateList;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListAgencyMandatesRequest extends FormRequest
{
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
            'search_in' => ['nullable', Rule::in(MandateList::SEARCH_FIELDS)],
            'view' => ['nullable', Rule::in(MandateList::VIEWS)],
            'state' => ['nullable', Rule::in(ListMandantsRequest::MANDATE_STATES)],
            'mandant' => ['nullable', 'uuid'],
            'city' => ['nullable', 'string', 'max:100'],
            'fee_kind' => ['nullable', Rule::enum(FeeKind::class)],
            'end_from' => ['nullable', 'date_format:Y-m-d'],
            'end_to' => ['nullable', 'date_format:Y-m-d'],
            'sort' => ['nullable', Rule::in(MandateList::SORTS)],
            'direction' => ['nullable', Rule::in(['asc', 'desc'])],
            'page' => ['nullable', 'integer', 'min:1', 'max:10000'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ];
    }

    public function filters(): MandateFilters
    {
        $this->validated();

        return new MandateFilters(
            search: $this->text('q'),
            searchIn: $this->text('search_in') ?? 'all',
            view: $this->text('view') ?? 'all',
            state: $this->text('state'),
            mandantPartyId: $this->text('mandant'),
            city: $this->text('city'),
            feeKind: $this->text('fee_kind'),
            endFrom: $this->text('end_from'),
            endTo: $this->text('end_to'),
            sort: $this->text('sort') ?? 'reference',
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
