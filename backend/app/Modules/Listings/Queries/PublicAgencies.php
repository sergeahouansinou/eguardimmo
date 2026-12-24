<?php

declare(strict_types=1);

namespace App\Modules\Listings\Queries;

use App\Modules\Geography\PublicApi\CityDirectory;
use App\Modules\Listings\Data\AgencyFilters;
use App\Modules\Listings\Data\AgencyPageData;
use App\Modules\Listings\Data\AgencyViewData;
use App\Modules\Listings\Data\AgencyZoneData;
use App\Modules\Listings\Data\ListingFilters;
use App\Modules\Listings\Data\ListingPageData;
use App\Modules\Listings\Enums\ErrorCode;
use App\Modules\Listings\Enums\ListingKind;
use App\Modules\Listings\Enums\ListingSort;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Models\Listing;
use App\Modules\Listings\Support\AgencyCursor;
use App\Modules\Organizations\Data\PublicAgencyData;
use App\Modules\Organizations\PublicApi\AgencyDirectory;
use App\Shared\Tenancy\AcrossOrganizations;

/**
 * Agences visibles du public : une fiche publique activée (Organizations) et au moins une annonce publiée. Les annonces et les avis d'une agence ne sont lus qu'à travers ses annonces publiées.
 */
final readonly class PublicAgencies
{
    public function __construct(
        private AgencyDirectory $agences,
        private CityDirectory $villes,
        private PublicListings $annonces,
        private ListingReviews $avis,
    ) {}

    public function page(AgencyFilters $filtres): AgencyPageData
    {
        $comptes = $this->counts();
        $visibles = $this->visible($comptes, $filtres->query, $filtres->zone);
        $apres = $filtres->after === null ? null : AgencyCursor::decode($filtres->after);

        if ($apres !== null) {
            $visibles = array_values(array_filter($visibles, fn (PublicAgencyData $a): bool => strcmp($a->sortKey(), $apres) > 0));
        }

        $tranche = array_slice($visibles, 0, $filtres->perPage);
        $dernier = $tranche === [] ? null : $tranche[array_key_last($tranche)];
        $suite = count($visibles) > $filtres->perPage;

        return new AgencyPageData(
            array_map(fn (PublicAgencyData $a): AgencyViewData => $this->view($a, $comptes[$a->organizationId], null), $tranche),
            $suite,
            $suite && $dernier !== null ? AgencyCursor::encode($dernier->sortKey()) : null,
        );
    }

    /**
     * @return list<AgencyZoneData> par nombre d'agences décroissant, puis par nom
     */
    public function zones(): array
    {
        $zones = [];

        foreach ($this->visible($this->counts(), null, null) as $agence) {
            $zone = $this->villes->zoneOf($agence->country, $agence->postalCode);

            if ($zone === null) {
                continue;
            }

            $zones[$zone->slug] = new AgencyZoneData($zone->slug, $zone->name, ($zones[$zone->slug]->count ?? 0) + 1);
        }

        $liste = array_values($zones);
        usort($liste, fn (AgencyZoneData $a, AgencyZoneData $b): int => [$b->count, $a->name] <=> [$a->count, $b->name]);

        return $liste;
    }

    public function show(string $ref): AgencyViewData
    {
        $agence = $this->resolve($ref);
        $resume = $this->avis->agencySummary($agence->organizationId);

        return $this->view($agence, $this->counts()[$agence->organizationId], $resume->count === 0 ? null : $resume->average, $resume->count);
    }

    /**
     * Introuvable de la même façon pour une référence mal formée, inconnue, désactivée ou sans annonce publiée.
     */
    public function resolve(string $ref): PublicAgencyData
    {
        $agence = $this->agences->find($ref);

        if ($agence === null || ! isset($this->counts()[$agence->organizationId])) {
            throw ErrorCode::AgencyNotFound->problem();
        }

        return $agence;
    }

    public function listings(string $ref, ?ListingKind $genre, int $parPage, ?string $apres): ListingPageData
    {
        $agence = $this->resolve($ref);

        return $this->annonces->search(new ListingFilters(null, $genre, null, null, null, null, [], ListingSort::Recent, $parPage, $apres), $agence->organizationId);
    }

    /**
     * @return array<string, array{short: int, long: int}> annonces publiées par organisation
     */
    private function counts(): array
    {
        $comptes = [];
        $lignes = AcrossOrganizations::query(Listing::class)
            ->where('status', ListingStatus::Published->value)
            ->selectRaw('organization_id, kind, count(*) as total')
            ->groupBy('organization_id', 'kind')
            ->get();

        foreach ($lignes as $ligne) {
            $organisation = (string) $ligne->getAttribute('organization_id');
            $comptes[$organisation] ??= ['short' => 0, 'long' => 0];
            $comptes[$organisation][$ligne->kind === ListingKind::ShortStay ? 'short' : 'long'] += (int) $ligne->getAttribute('total');
        }

        return $comptes;
    }

    /**
     * @param  array<string, array{short: int, long: int}>  $comptes
     * @return list<PublicAgencyData>
     */
    private function visible(array $comptes, ?string $nom, ?string $zone): array
    {
        $agences = $this->agences->among(array_keys($comptes), $nom);

        if ($zone === null) {
            return $agences;
        }

        return array_values(array_filter($agences, fn (PublicAgencyData $a): bool => $this->villes->zoneOf($a->country, $a->postalCode)?->slug === $zone));
    }

    /**
     * @param  array{short: int, long: int}  $compte
     */
    private function view(PublicAgencyData $a, array $compte, ?float $note, int $nombreAvis = 0): AgencyViewData
    {
        return new AgencyViewData(
            ref: $a->ref,
            name: $a->name,
            legalName: $a->legalName,
            siren: $a->siren,
            professionalCard: $a->professionalCard,
            addressLine: $a->addressLine,
            postalCode: $a->postalCode,
            city: $a->city,
            verified: $a->verified,
            memberSince: $a->memberSince,
            phone: $a->phone,
            email: $a->email,
            listingsCount: $compte['short'] + $compte['long'],
            shortTermCount: $compte['short'],
            longTermCount: $compte['long'],
            ratingAverage: $note,
            ratingCount: $nombreAvis,
        );
    }
}
