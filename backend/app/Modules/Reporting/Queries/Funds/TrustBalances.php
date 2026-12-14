<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Funds;

use App\Modules\Accounting\Data\LeaseHoldingData;
use App\Modules\Accounting\Data\ThirdPartyHoldingsData;
use App\Modules\Accounting\PublicApi\LedgerAggregates;
use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Leases\PublicApi\LeaseParticipants;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\OwnerFunds\PublicApi\OwnerClosingDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Modules\Reporting\Support\AgencyShape;
use App\Modules\Reporting\Support\Amount;
use Carbon\CarbonImmutable;
use Money\Currency;

/**
 * Fonds détenus pour le compte de tiers, par mandant ou par bail : mêmes comptes que l'équation de cantonnement.
 */
final readonly class TrustBalances
{
    public function __construct(
        private LedgerAggregates $grandLivre,
        private OwnerClosingDirectory $controles,
        private PartyDirectory $parties,
        private LeaseDirectory $baux,
        private LeaseParticipants $participants,
        private UnitDirectory $lots,
        private OrganizationDirectory $organisations,
    ) {}

    /**
     * @param  'mandant'|'lease'  $group
     * @return array<string, mixed>
     */
    public function of(CarbonImmutable $asOf, string $group): array
    {
        $devise = $this->organisations->currency();
        $couverture = $this->grandLivre->trustCoverage($devise, $asOf);
        $detentions = $this->grandLivre->thirdPartyHoldings($devise, $asOf);
        $parMandant = $this->mandantRows($detentions, $devise, $asOf);
        $identite = $this->organisations->legalIdentity();
        $garantie = $identite?->guaranteeAmount;
        $detenu = (int) $couverture->required->getAmount();
        $tiers = $this->controles->trustAccount();
        $lignes = $group === 'lease' ? $this->leaseRows($detentions, $devise, $asOf) : $parMandant;
        $total = fn (string $cle): array => Amount::minor(array_sum(array_map(fn (array $l): int => $l[$cle]['amount'] ?? 0, $lignes)), $devise);

        return [
            'as_of' => $asOf->toDateString(),
            'group' => $group,
            'currency' => $devise->getCode(),
            'kpis' => [
                'held' => Amount::minor($detenu, $devise),
                'trust_bank' => Amount::of($couverture->trustBank),
                'surplus' => Amount::of($couverture->surplus),
                'covered' => $couverture->covered,
                'deposits' => [
                    'amount' => Amount::of($couverture->securityDeposits),
                    'lease_count' => count(array_filter($detentions->leases, fn (LeaseHoldingData $b): bool => $b->deposits->isPositive())),
                ],
                'guarantee' => $garantie === null || $garantie <= 0 ? null : [
                    'amount' => Amount::minor($garantie, $devise),
                    'provider' => $identite->guaranteeProvider,
                    'used_basis_points' => intdiv(max(0, $detenu) * 10_000, $garantie),
                ],
                'bank' => $tiers === null ? null : [
                    'last4' => $tiers->last4,
                    'bank_name' => $tiers->bankName,
                    'reconciled_on' => $tiers->reconciledOn,
                    'difference' => $tiers->unexplainedDifference === null ? null : Amount::of($tiers->unexplainedDifference),
                ],
            ],
            'counts' => ['mandants' => count($parMandant), 'leases' => count($detentions->leases)],
            'rows' => $lignes,
            'totals' => $group === 'lease'
                ? ['deposits' => $total('deposits'), 'advances' => $total('advances'), 'total' => $total('total')]
                : ['payable' => $total('payable'), 'deposits' => $total('deposits'), 'advances' => $total('advances'), 'total' => $total('total')],
        ];
    }

    /**
     * @return list<array<string, mixed>>
     */
    private function mandantRows(ThirdPartyHoldingsData $detentions, Currency $devise, CarbonImmutable $asOf): array
    {
        $dus = [];
        $depots = [];
        $avances = [];
        $derniers = $detentions->mandantLastEntry;

        foreach ($this->grandLivre->allOwnerFunds($devise, $asOf) as $id => $solde) {
            $montant = max(0, (int) $solde->payable->getAmount()) + max(0, (int) $solde->inTransit->getAmount());
            $montant === 0 || $dus[$id] = $montant;
        }

        foreach ($detentions->leases as $bail) {
            $id = (string) $bail->mandantPartyId;
            $depots[$id] = ($depots[$id] ?? 0) + (int) $bail->deposits->getAmount();
            $avances[$id] = ($avances[$id] ?? 0) + (int) $bail->advances->getAmount();
            $derniers[$id] = max($derniers[$id] ?? '', (string) $bail->lastEntryOn);
        }

        $ids = array_values(array_unique([...array_keys($dus), ...array_keys($depots)]));
        $cartes = $ids === [] ? [] : $this->parties->contactCards($ids);
        $lignes = array_map(fn (string $id): array => [
            'mandant' => AgencyShape::mandant($cartes[$id]),
            'payable' => Amount::minor($dus[$id] ?? 0, $devise),
            'deposits' => Amount::minor($depots[$id] ?? 0, $devise),
            'advances' => Amount::minor($avances[$id] ?? 0, $devise),
            'total' => Amount::minor(($dus[$id] ?? 0) + ($depots[$id] ?? 0) + ($avances[$id] ?? 0), $devise),
            'last_movement_on' => ($derniers[$id] ?? '') === '' ? null : $derniers[$id],
        ], $ids);
        usort($lignes, fn (array $a, array $b): int => strnatcasecmp($a['mandant']['display_name'], $b['mandant']['display_name']));

        return $lignes;
    }

    /**
     * @return list<array<string, mixed>>
     */
    private function leaseRows(ThirdPartyHoldingsData $detentions, Currency $devise, CarbonImmutable $asOf): array
    {
        if ($detentions->leases === []) {
            return [];
        }

        $ids = array_map(fn (LeaseHoldingData $b): string => $b->leaseId, $detentions->leases);
        $baux = [];

        foreach ($this->baux->findMany($ids) as $trouve) {
            $baux[$trouve->id] = $trouve;
        }

        $occupants = $this->participants->tenantsAtMany($ids, $asOf);
        $personnes = [];

        foreach ($occupants as $parBail) {
            foreach ($parBail as $p) {
                $personnes[$p->partyId] = $p->partyId;
            }
        }

        $mandants = array_values(array_unique(array_map(fn (LeaseHoldingData $b): string => (string) $b->mandantPartyId, $detentions->leases)));
        $cartes = $this->parties->contactCards($mandants);
        $noms = $personnes === [] ? [] : $this->parties->findMany(array_values($personnes));
        $lotIds = [];

        foreach ($baux as $bail) {
            foreach ($bail->units as $u) {
                $lotIds[$u->unitId] = $u->unitId;
            }
        }

        $lots = $lotIds === [] ? [] : $this->lots->findMany(array_values($lotIds));
        $lignes = array_map(function (LeaseHoldingData $b) use ($baux, $occupants, $noms, $lots, $cartes): array {
            $bail = $baux[$b->leaseId];

            return [
                'lease' => ['id' => $bail->id, 'reference' => $bail->reference],
                'units' => array_map(fn ($u): array => ['id' => $u->unitId, 'reference' => $lots[$u->unitId]->reference], $bail->units),
                'tenants' => array_map(fn ($p): array => ['id' => $p->partyId, 'display_name' => $noms[$p->partyId]->displayName], $occupants[$b->leaseId] ?? []),
                'mandant' => AgencyShape::mandant($cartes[(string) $b->mandantPartyId]),
                'deposits' => Amount::of($b->deposits),
                'advances' => Amount::of($b->advances),
                'total' => Amount::of($b->deposits->add($b->advances)),
                'last_movement_on' => $b->lastEntryOn,
            ];
        }, $detentions->leases);
        usort($lignes, fn (array $a, array $b): int => strnatcasecmp($a['lease']['reference'], $b['lease']['reference']));

        return $lignes;
    }
}
