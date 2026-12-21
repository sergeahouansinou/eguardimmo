<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Requests;

use App\Modules\Listings\Data\ListingFilters;
use App\Modules\Listings\Enums\ListingSort;
use App\Modules\Listings\Http\Concerns\FiltersListings;
use Illuminate\Foundation\Http\FormRequest;

final class CountListingsRequest extends FormRequest
{
    use FiltersListings;

    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return $this->filterRules();
    }

    public function filters(): ListingFilters
    {
        return $this->listingFilters(ListingSort::Relevance, 1, null);
    }
}
