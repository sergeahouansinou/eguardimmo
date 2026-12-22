<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Requests;

use App\Modules\Inspections\Enums\InspectionKind;
use App\Modules\Inspections\Enums\InspectionPerformer;
use App\Modules\Inspections\Enums\InspectionStatus;
use App\Modules\Reporting\Data\InspectionFilters;
use App\Modules\Reporting\Queries\Tenancy\InspectionList;
use App\Modules\Reporting\Support\ReadsListParameters;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListTenancyInspectionsRequest extends FormRequest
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
            ...$this->listRules(['tenant', 'property'], InspectionList::VIEWS, ['date', 'unit']),
            'kind' => ['nullable', Rule::enum(InspectionKind::class)],
            'date_from' => ['nullable', 'date_format:Y-m-d'],
            'date_to' => ['nullable', 'date_format:Y-m-d'],
            'performed_by' => ['nullable', Rule::enum(InspectionPerformer::class)],
            'property' => ['nullable', 'uuid'],
            'lease' => ['nullable', 'uuid'],
            'published' => ['nullable', 'in:0,1'],
            'status' => ['nullable', Rule::enum(InspectionStatus::class)],
        ];
    }

    public function filters(): InspectionFilters
    {
        $this->validated();
        $tri = $this->text('sort') ?? 'date';

        return new InspectionFilters(
            search: $this->text('q'),
            searchIn: $this->text('search_in') ?? 'all',
            kind: $this->text('kind'),
            dateFrom: $this->text('date_from'),
            dateTo: $this->text('date_to'),
            performedBy: $this->text('performed_by'),
            propertyId: $this->text('property'),
            leaseId: $this->text('lease'),
            published: $this->text('published') === null ? null : $this->text('published') === '1',
            status: $this->text('status'),
            view: $this->text('view') ?? 'all',
            sort: $tri,
            descending: $this->filled('direction') ? $this->text('direction') === 'desc' : $tri === 'date',
            page: $this->page(),
            perPage: $this->perPage(),
        );
    }
}
