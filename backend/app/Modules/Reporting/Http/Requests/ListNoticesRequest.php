<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Requests;

use App\Modules\Reporting\Data\NoticeFilters;
use App\Modules\Reporting\Queries\Tenancy\NoticeList;
use App\Modules\Reporting\Support\ReadsListParameters;
use Illuminate\Foundation\Http\FormRequest;

final class ListNoticesRequest extends FormRequest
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
            ...$this->listRules(['tenant', 'property'], NoticeList::VIEWS, ['departure', 'received', 'tenant']),
            'departure_from' => ['nullable', 'date_format:Y-m-d'],
            'departure_to' => ['nullable', 'date_format:Y-m-d'],
            'mandant' => ['nullable', 'uuid'],
            'property' => ['nullable', 'uuid'],
            'lease' => ['nullable', 'uuid'],
        ];
    }

    public function filters(): NoticeFilters
    {
        $this->validated();

        return new NoticeFilters(
            search: $this->text('q'),
            searchIn: $this->text('search_in') ?? 'all',
            departureFrom: $this->text('departure_from'),
            departureTo: $this->text('departure_to'),
            mandantId: $this->text('mandant'),
            propertyId: $this->text('property'),
            leaseId: $this->text('lease'),
            view: $this->text('view') ?? 'current',
            sort: $this->text('sort') ?? 'departure',
            descending: $this->text('direction') === 'desc',
            page: $this->page(),
            perPage: $this->perPage(),
        );
    }
}
