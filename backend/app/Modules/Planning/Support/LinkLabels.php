<?php

declare(strict_types=1);

namespace App\Modules\Planning\Support;

use App\Modules\Leases\PublicApi\LeaseParticipants;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Planning\Data\LinkLabelsData;
use App\Modules\Properties\PublicApi\UnitDirectory;
use Carbon\CarbonImmutable;

/**
 * Libellés des biens, lots et locataires liés à des tâches ou à des événements, en un nombre de requêtes constant.
 */
final readonly class LinkLabels
{
    public function __construct(
        private UnitDirectory $lots,
        private LeaseParticipants $participants,
        private PartyDirectory $parties,
    ) {}

    /**
     * @param  list<string|null>  $unitIds
     * @param  list<string|null>  $propertyIds
     * @param  list<string|null>  $leaseIds
     */
    public function of(array $unitIds, array $propertyIds, array $leaseIds, CarbonImmutable $date): LinkLabelsData
    {
        $lots = array_values(array_unique(array_filter($unitIds)));
        $biens = array_values(array_unique(array_filter($propertyIds)));
        $baux = array_values(array_unique(array_filter($leaseIds)));

        return new LinkLabelsData(
            $lots === [] ? [] : $this->lots->findMany($lots),
            $biens === [] ? [] : array_map(fn ($bien): string => $bien->name, $this->lots->findProperties($biens)),
            $this->tenants($baux, $date),
        );
    }

    /**
     * @param  list<string>  $leaseIds
     * @return array<string, list<array{id: string, name: string}>>
     */
    private function tenants(array $leaseIds, CarbonImmutable $date): array
    {
        $lignes = $this->participants->tenantsAtMany($leaseIds, $date);
        $ids = [];

        foreach ($lignes as $duBail) {
            foreach ($duBail as $ligne) {
                $ids[$ligne->partyId] = true;
            }
        }

        if ($ids === []) {
            return [];
        }

        $fiches = $this->parties->contactCards(array_keys($ids));
        $resultat = [];

        foreach ($lignes as $bail => $duBail) {
            foreach ($duBail as $ligne) {
                if (isset($fiches[$ligne->partyId])) {
                    $resultat[$bail][] = ['id' => $ligne->partyId, 'name' => $fiches[$ligne->partyId]->displayName];
                }
            }
        }

        return $resultat;
    }
}
