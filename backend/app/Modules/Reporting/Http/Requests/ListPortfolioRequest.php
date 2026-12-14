<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Requests;

use App\Modules\Leases\Enums\LettingKind;
use App\Modules\Reporting\Data\PortfolioFilters;
use App\Modules\Reporting\Enums\PortfolioSearchField;
use App\Modules\Reporting\Enums\PortfolioSort;
use App\Modules\Reporting\Enums\PortfolioView;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListPortfolioRequest extends FormRequest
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
            'search_in' => ['nullable', Rule::enum(PortfolioSearchField::class)],
            'letting' => ['nullable', Rule::enum(LettingKind::class)],
            'unit_type' => ['nullable', 'uuid'],
            'city' => ['nullable', 'string', 'max:100'],
            'mandant' => ['nullable', 'uuid'],
            'tenant' => ['nullable', 'uuid'],
            'property' => ['nullable', 'uuid'],
            'debt' => ['nullable', 'boolean'],
            'view' => ['nullable', Rule::enum(PortfolioView::class)],
            'sort' => ['nullable', Rule::enum(PortfolioSort::class)],
            'direction' => ['nullable', Rule::in(['asc', 'desc'])],
            'page' => ['nullable', 'integer', 'min:1', 'max:10000'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ];
    }

    public function filters(): PortfolioFilters
    {
        $this->validated();

        return new PortfolioFilters(
            search: $this->text('q'),
            searchIn: PortfolioSearchField::tryFrom((string) $this->text('search_in')) ?? PortfolioSearchField::All,
            letting: LettingKind::tryFrom((string) $this->text('letting')),
            unitTypeTermId: $this->text('unit_type'),
            city: $this->text('city'),
            mandantPartyId: $this->text('mandant'),
            tenantPartyId: $this->text('tenant'),
            propertyId: $this->text('property'),
            withDebt: $this->filled('debt') ? $this->boolean('debt') : null,
            view: PortfolioView::tryFrom((string) $this->text('view')) ?? PortfolioView::All,
            sort: PortfolioSort::tryFrom((string) $this->text('sort')) ?? PortfolioSort::Address,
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
