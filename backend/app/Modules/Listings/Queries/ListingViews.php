<?php

declare(strict_types=1);

namespace App\Modules\Listings\Queries;

use App\Modules\Geography\Data\CityData;
use App\Modules\Geography\PublicApi\CityDirectory;
use App\Modules\Listings\Data\ListingViewData;
use App\Modules\Listings\Models\Listing;
use App\Modules\Listings\Models\ListingFavorite;
use App\Modules\Listings\Support\ApproximateLocation;
use App\Modules\Organizations\PublicApi\AgencyDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use Carbon\CarbonImmutable;

final readonly class ListingViews
{
    public function __construct(
        private CityDirectory $villes,
        private OrganizationDirectory $organisations,
        private AgencyDirectory $agences,
        private ListingPhotos $photos,
    ) {}

    /**
     * @param  list<Listing>  $annonces
     * @param  array<string, CarbonImmutable>  $favoritedAt  date d'ajout aux favoris par identifiant d'annonce
     * @return list<ListingViewData>
     */
    public function many(array $annonces, bool $withHost, array $favoritedAt = []): array
    {
        $villes = $this->villes->findMany(array_values(array_unique(array_filter(array_map(fn (Listing $a): ?string => $a->city_id, $annonces)))));
        $idsOrganisations = array_values(array_unique(array_map(fn (Listing $a): string => $a->organization_id, $annonces)));
        $hotes = $withHost ? $this->organisations->names($idsOrganisations) : [];
        $agences = $withHost ? $this->agences->refs($idsOrganisations) : [];

        $favoris = $annonces === [] ? [] : ListingFavorite::query()
            ->whereIn('listing_id', array_map(fn (Listing $a): string => $a->id, $annonces))
            ->selectRaw('listing_id, count(*) as total')
            ->groupBy('listing_id')
            ->pluck('total', 'listing_id')
            ->all();

        $photos = $this->photos->forListings(array_combine(array_map(fn (Listing $a): string => $a->id, $annonces), array_map(fn (Listing $a): string => $a->public_ref, $annonces)));

        return array_map(fn (Listing $a): ListingViewData => new ListingViewData(
            id: $a->id,
            ref: $a->public_ref,
            kind: $a->kind,
            category: $a->category,
            title: $a->title,
            description: $a->description,
            city: $a->city_id === null ? null : ($villes[$a->city_id] ?? null),
            neighbourhood: $a->neighbourhood,
            priceMinor: $a->price_minor,
            currency: $a->currency,
            priceUnit: $a->price_unit,
            capacity: $a->capacity,
            areaM2: $a->area_m2,
            rooms: $a->rooms,
            amenities: $a->amenities,
            minNights: $a->min_nights,
            cancellationPolicy: $a->cancellation_policy,
            depositMinor: $a->deposit_minor,
            status: $a->status,
            publishedAt: $a->published_at === null ? null : CarbonImmutable::instance($a->published_at),
            lockVersion: $a->lock_version,
            unitId: $a->unit_id,
            hostName: $hotes[$a->organization_id] ?? null,
            missing: $a->missingForPublication(),
            favoritesCount: (int) ($favoris[$a->id] ?? 0),
            photos: $photos[$a->id] ?? [],
            location: self::location($a, $villes),
            agencyRef: $agences[$a->organization_id] ?? null,
            favoritedAt: $favoritedAt[$a->id] ?? null,
        ), $annonces);
    }

    /**
     * @param  array<string, CityData>  $villes
     * @return array{lat: float, lng: float}|null
     */
    private static function location(Listing $annonce, array $villes): ?array
    {
        $ville = $annonce->city_id === null ? null : ($villes[$annonce->city_id] ?? null);

        return $ville?->latitude === null || $ville->longitude === null ? null : ApproximateLocation::of($ville->latitude, $ville->longitude, $annonce->public_ref);
    }

    public function one(Listing $annonce, bool $withHost = false): ListingViewData
    {
        return $this->many([$annonce], $withHost)[0];
    }
}
