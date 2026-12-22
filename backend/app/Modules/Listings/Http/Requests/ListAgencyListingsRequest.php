<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Requests;

use App\Modules\Listings\Enums\ListingKind;
use App\Modules\Listings\Enums\ListingSort;
use App\Modules\Listings\Queries\PublicListings;
use App\Shared\Http\PaginatesWithCursor;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListAgencyListingsRequest extends FormRequest
{
    use PaginatesWithCursor;

    private const int ANNONCES_PAR_PAGE_MAX = 24;

    private const int ANNONCES_PAR_PAGE = 12;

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
            'kind' => ['nullable', 'string', Rule::enum(ListingKind::class)],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:'.self::ANNONCES_PAR_PAGE_MAX],
            'after' => $this->paginationRules(PublicListings::cursorColumns(ListingSort::Recent))['cursor'],
        ];
    }

    public function kind(): ?ListingKind
    {
        return $this->filled('kind') ? ListingKind::from((string) $this->validated('kind')) : null;
    }

    public function limit(): int
    {
        return $this->filled('per_page') ? (int) $this->validated('per_page') : self::ANNONCES_PAR_PAGE;
    }

    public function afterCursor(): ?string
    {
        return $this->filled('after') ? (string) $this->validated('after') : null;
    }
}
