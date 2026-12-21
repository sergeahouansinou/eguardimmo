<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Requests;

use App\Modules\Listings\Data\ListingFilters;
use App\Modules\Listings\Enums\ListingSort;
use App\Modules\Listings\Http\Concerns\FiltersListings;
use App\Modules\Listings\Queries\PublicListings;
use App\Shared\Http\PaginatesWithCursor;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class SearchListingsRequest extends FormRequest
{
    use FiltersListings;
    use PaginatesWithCursor;

    private const int RECHERCHE_PAR_PAGE_MAX = 24;

    private const int RECHERCHE_PAR_PAGE = 12;

    public function authorize(): bool
    {
        return true;
    }

    /**
     * Le curseur se nomme `after` ; ses colonnes dépendent du tri, un curseur d'un autre tri est refusé.
     *
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        $tri = is_string($this->input('sort')) ? ListingSort::tryFrom($this->input('sort')) ?? ListingSort::Relevance : ListingSort::Relevance;
        $curseur = $this->paginationRules(PublicListings::cursorColumns($tri))['cursor'];

        return [
            ...$this->filterRules(),
            'per_page' => ['nullable', 'integer', 'min:1', 'max:'.self::RECHERCHE_PAR_PAGE_MAX],
            'after' => $curseur,
            'sort' => ['nullable', Rule::enum(ListingSort::class)],
        ];
    }

    public function filters(): ListingFilters
    {
        return $this->listingFilters(
            ListingSort::tryFrom((string) $this->validated('sort')) ?? ListingSort::Relevance,
            $this->filled('per_page') ? (int) $this->validated('per_page') : self::RECHERCHE_PAR_PAGE,
            $this->filled('after') ? (string) $this->validated('after') : null,
        );
    }
}
