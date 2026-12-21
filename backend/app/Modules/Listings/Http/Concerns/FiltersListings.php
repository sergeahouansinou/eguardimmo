<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Concerns;

use App\Modules\Listings\Data\ListingFilters;
use App\Modules\Listings\Enums\Amenity;
use App\Modules\Listings\Enums\ListingCategory;
use App\Modules\Listings\Enums\ListingKind;
use App\Modules\Listings\Enums\ListingSort;
use App\Modules\Listings\Support\PlainText;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/**
 * Filtres communs à la recherche d'annonces et à son compteur : le compteur répond toujours pour les mêmes critères que la liste.
 *
 * @phpstan-require-extends FormRequest
 */
trait FiltersListings
{
    /**
     * @return array<string, list<mixed>>
     */
    protected function filterRules(): array
    {
        return [
            'q' => [...PlainText::line(80), 'min:2'],
            'place' => ['nullable', 'string', 'max:140', 'regex:/^[a-z0-9-]+$/'],
            'kind' => ['nullable', Rule::enum(ListingKind::class)],
            'category' => ['nullable', Rule::enum(ListingCategory::class)],
            'guests' => ['nullable', 'integer', 'min:1', 'max:50'],
            'min_price' => ['nullable', 'integer', 'min:0', 'max:100000000'],
            'max_price' => ['nullable', 'integer', 'min:0', 'max:100000000', ...($this->filled('min_price') ? ['gte:min_price'] : [])],
            'amenities' => ['nullable', 'array', 'max:'.count(Amenity::cases())],
            'amenities.*' => ['string', Rule::enum(Amenity::class)],
        ];
    }

    protected function listingFilters(ListingSort $tri, int $parPage, ?string $apres): ListingFilters
    {
        /** @var list<string> $equipements */
        $equipements = array_values(array_unique((array) $this->validated('amenities', [])));

        return new ListingFilters(
            place: $this->filled('place') ? (string) $this->validated('place') : null,
            kind: $this->filled('kind') ? ListingKind::from((string) $this->validated('kind')) : null,
            category: $this->filled('category') ? ListingCategory::from((string) $this->validated('category')) : null,
            guests: $this->filled('guests') ? (int) $this->validated('guests') : null,
            minPrice: $this->filled('min_price') ? (int) $this->validated('min_price') : null,
            maxPrice: $this->filled('max_price') ? (int) $this->validated('max_price') : null,
            amenities: $equipements,
            sort: $tri,
            perPage: $parPage,
            after: $apres,
            query: $this->filled('q') ? (string) $this->validated('q') : null,
        );
    }
}
