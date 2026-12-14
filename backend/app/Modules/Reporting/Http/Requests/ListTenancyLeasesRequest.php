<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Requests;

use App\Modules\Leases\Enums\LettingKind;
use App\Modules\Reporting\Data\LeaseListFilters;
use App\Modules\Reporting\Queries\Tenancy\LeaseList;
use App\Modules\Reporting\Support\ReadsListParameters;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListTenancyLeasesRequest extends FormRequest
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
            ...$this->listRules(['reference', 'tenant', 'address'], LeaseList::VIEWS, ['reference', 'tenant', 'unit', 'rent', 'start', 'end', 'debt']),
            'letting' => ['nullable', Rule::enum(LettingKind::class)],
            'state' => ['nullable', Rule::in(LeaseList::STATES)],
            'end_from' => ['nullable', 'date_format:Y-m-d'],
            'end_to' => ['nullable', 'date_format:Y-m-d'],
            'mandant' => ['nullable', 'uuid'],
            'tenant' => ['nullable', 'uuid'],
            'property' => ['nullable', 'uuid'],
        ];
    }

    public function filters(): LeaseListFilters
    {
        $this->validated();

        return new LeaseListFilters(
            search: $this->text('q'),
            searchIn: $this->text('search_in') ?? 'all',
            letting: $this->text('letting'),
            state: $this->text('state'),
            endFrom: $this->text('end_from'),
            endTo: $this->text('end_to'),
            mandantId: $this->text('mandant'),
            tenantId: $this->text('tenant'),
            propertyId: $this->text('property'),
            view: $this->text('view') ?? 'running',
            sort: $this->text('sort') ?? 'reference',
            descending: $this->text('direction') === 'desc',
            page: $this->page(),
            perPage: $this->perPage(),
        );
    }
}
