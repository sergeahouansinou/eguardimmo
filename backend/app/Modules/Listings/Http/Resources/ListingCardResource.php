<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Resources;

use App\Modules\Listings\Data\ListingViewData;
use App\Modules\Listings\Support\ListingPhotoRules;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Carte publique : ville et quartier seulement, jamais l'identifiant ni l'organisation ; `location` est une position approximative d'épingle (centre de la ville décalé d'au plus 600 m), jamais une coordonnée exacte.
 *
 * @property ListingViewData $resource
 */
final class ListingCardResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $a = $this->resource;

        return [
            'ref' => $a->ref,
            'kind' => $a->kind->value,
            'category' => $a->category->value,
            'title' => $a->title,
            'city' => $a->city === null ? null : ['slug' => $a->city->slug, 'name' => $a->city->name, 'postal_code' => $a->city->postalCode],
            'neighbourhood' => $a->neighbourhood,
            'price' => ['amount' => $a->priceMinor, 'currency' => $a->currency],
            'price_unit' => $a->priceUnit->value,
            'capacity' => $a->capacity,
            'rooms' => $a->rooms,
            'area_m2' => $a->areaM2,
            'amenities' => $a->amenities,
            'min_nights' => $a->minNights,
            'location' => $a->location,
            'host' => ['name' => $a->hostName, 'agency_ref' => $a->agencyRef],
            'published_at' => $a->publishedAt?->toIso8601String(),
            'favorites_count' => $a->favoritesCount,
            'favorited_at' => $a->favoritedAt?->toIso8601String(),
            'cover_url' => $a->photos === [] ? null : ListingPhotoRules::url($a->ref, $a->photos[0]->id),
        ];
    }
}
