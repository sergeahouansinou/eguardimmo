<?php

declare(strict_types=1);

namespace App\Modules\Listings\Queries;

use App\Modules\Geography\PublicApi\CityDirectory;
use App\Modules\Listings\Data\ListingFilters;
use App\Modules\Listings\Data\ListingMapData;
use App\Modules\Listings\Data\MapBounds;
use App\Modules\Listings\Models\Listing;
use App\Modules\Listings\Support\ApproximateLocation;
use App\Shared\Tenancy\AcrossOrganizations;

/**
 * Annonces publiées dont la position approximative d'épingle tombe dans le rectangle : la position se calcule en PHP (HMAC), le filtre SQL ne porte que sur les villes proches du rectangle.
 */
final readonly class MapListings
{
    public const int PINS_MAX = 60;

    public const int CANDIDATES_MAX = 5000;

    public function __construct(
        private PublicListings $annonces,
        private CityDirectory $villes,
        private ListingViews $vues,
    ) {}

    public function handle(ListingFilters $filtres, MapBounds $zone): ListingMapData
    {
        $requete = $this->annonces->filtered($filtres);
        $marge = ApproximateLocation::MARGIN_DEGREES;
        $idsVilles = $requete === null ? [] : $this->villes->idsWithin($zone->south - $marge, $zone->west - $marge, $zone->north + $marge, $zone->east + $marge);

        if ($requete === null || $idsVilles === []) {
            return new ListingMapData([], 0, false);
        }

        $candidates = $requete->whereIn('city_id', $idsVilles)->orderByDesc('published_at')->orderByDesc('id')->limit(self::CANDIDATES_MAX + 1)->get(['id', 'public_ref', 'city_id']);
        $coupe = $candidates->count() > self::CANDIDATES_MAX;
        $coordonnees = $this->villes->findMany($idsVilles);
        $retenues = [];

        foreach ($candidates->take(self::CANDIDATES_MAX) as $annonce) {
            $ville = $annonce->city_id === null ? null : ($coordonnees[$annonce->city_id] ?? null);

            if ($ville?->latitude === null || $ville->longitude === null) {
                continue;
            }

            $position = ApproximateLocation::of($ville->latitude, $ville->longitude, $annonce->public_ref);

            if ($zone->contains($position['lat'], $position['lng'])) {
                $retenues[] = $annonce->id;
            }
        }

        $affichees = array_slice($retenues, 0, self::PINS_MAX);
        $modeles = AcrossOrganizations::query(Listing::class)->whereIn('id', $affichees)->get()->keyBy('id');
        $ordonnees = [];

        foreach ($affichees as $id) {
            $modele = $modeles[$id] ?? null;

            if ($modele instanceof Listing) {
                $ordonnees[] = $modele;
            }
        }

        return new ListingMapData($this->vues->many($ordonnees, true), count($retenues), count($retenues) > self::PINS_MAX || $coupe);
    }
}
