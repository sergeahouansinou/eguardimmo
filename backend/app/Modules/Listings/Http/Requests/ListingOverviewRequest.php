<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Requests;

use App\Modules\Listings\Data\ListingOverviewFilters;
use App\Modules\Listings\Enums\ListingKind;
use App\Modules\Listings\Queries\ListingOverview;
use App\Shared\Http\ReadsListWindow;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListingOverviewRequest extends FormRequest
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
            ...$this->windowRules(ListingOverview::SORTS),
            'view' => ['nullable', Rule::in(ListingOverview::VIEWS)],
            'kind' => ['nullable', Rule::enum(ListingKind::class)],
            'city_id' => ['nullable', 'uuid'],
            'price_min' => ['nullable', 'integer', 'min:0'],
            'price_max' => ['nullable', 'integer', 'min:0'],
        ];
    }

    public function filters(): ListingOverviewFilters
    {
        $this->validated();
        $tri = $this->text('sort') ?? 'created_at';

        return new ListingOverviewFilters(
            search: $this->text('q'),
            view: $this->text('view') ?? 'all',
            kind: $this->filled('kind') ? ListingKind::from((string) $this->validated('kind')) : null,
            cityId: $this->text('city_id'),
            priceMin: $this->number('price_min'),
            priceMax: $this->number('price_max'),
            sort: $tri,
            descending: ($this->text('direction') ?? ($tri === 'created_at' ? 'desc' : 'asc')) === 'desc',
            page: $this->pageNumber(),
            perPage: $this->perPage(),
        );
    }
}
