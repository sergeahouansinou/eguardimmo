<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Requests;

use App\Modules\Listings\Data\ReviewFilters;
use App\Modules\Listings\Enums\ReviewSort;
use App\Modules\Listings\Queries\ListingReviews;
use App\Shared\Http\PaginatesWithCursor;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListReviewsRequest extends FormRequest
{
    use PaginatesWithCursor;

    private const int AVIS_PAR_PAGE_MAX = 50;

    private const int AVIS_PAR_PAGE = 20;

    public function authorize(): bool
    {
        return true;
    }

    /**
     * Les colonnes du curseur dépendent du tri : un curseur d'un autre tri est refusé.
     *
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        $tri = is_string($this->input('sort')) ? ReviewSort::tryFrom($this->input('sort')) ?? ReviewSort::Recent : ReviewSort::Recent;

        return [
            ...$this->paginationRules(ListingReviews::cursorColumns($tri)),
            'per_page' => ['nullable', 'integer', 'min:1', 'max:'.self::AVIS_PAR_PAGE_MAX],
            'rating' => ['nullable', 'integer', Rule::in([5, 4, 3])],
            'sort' => ['nullable', Rule::enum(ReviewSort::class)],
        ];
    }

    public function filters(): ReviewFilters
    {
        return new ReviewFilters(
            rating: $this->filled('rating') ? (int) $this->validated('rating') : null,
            sort: ReviewSort::tryFrom((string) $this->validated('sort')) ?? ReviewSort::Recent,
            perPage: $this->filled('per_page') ? (int) $this->validated('per_page') : self::AVIS_PAR_PAGE,
            cursor: $this->filled('cursor') ? (string) $this->validated('cursor') : null,
        );
    }
}
