<?php

declare(strict_types=1);

namespace App\Modules\Listings\Queries;

use App\Modules\Listings\Data\ListingPhotoData;
use App\Modules\Listings\Enums\ErrorCode;
use App\Modules\Listings\Models\Listing;
use App\Modules\Listings\Models\ListingPhoto;
use Illuminate\Support\Str;

final readonly class ListingPhotos
{
    /**
     * @param  array<string, string>  $refs  référence publique par identifiant d'annonce
     * @return array<string, list<ListingPhotoData>> photos triées par position, par identifiant d'annonce
     */
    public function forListings(array $refs): array
    {
        if ($refs === []) {
            return [];
        }

        $resultat = [];

        foreach (ListingPhoto::query()->whereIn('listing_id', array_keys($refs))->orderBy('position')->get() as $photo) {
            $resultat[$photo->listing_id][] = new ListingPhotoData($photo->id, $refs[$photo->listing_id], $photo->position);
        }

        return $resultat;
    }

    public function find(Listing $annonce, string $photoId): ListingPhoto
    {
        return (Str::isUuid($photoId) ? ListingPhoto::query()->where('listing_id', $annonce->id)->whereKey($photoId)->first() : null) ?? throw ErrorCode::PhotoNotFound->problem();
    }
}
