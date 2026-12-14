<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Agency;

use App\Modules\Accounting\PublicApi\LedgerAggregates;
use App\Modules\Accounting\PublicApi\LedgerReader;
use App\Modules\Mandates\Data\MandateRecordData;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Reporting\Data\AgencyUnitData;
use App\Modules\Reporting\Data\MandantRowData;
use App\Modules\Reporting\Support\Amount;
use App\Modules\Reporting\Support\MandateState;
use Carbon\CarbonImmutable;

/**
 * Compose une ligne par mandant (partie titulaire d'au moins un mandat) : le nombre de requêtes ne dépend pas de leur nombre.
 */
final readonly class MandantRows
{
    public function __construct(
        private MandateDirectory $mandats,
        private PartyDirectory $parties,
        private LettingFacts $locations,
        private LedgerReader $lecteur,
        private LedgerAggregates $agregats,
        private OrganizationDirectory $organisations,
    ) {}

    /**
     * @return list<MandantRowData>
     */
    public function all(CarbonImmutable $jour): array
    {
        $parMandant = [];

        foreach ($this->mandats->records() as $mandat) {
            $parMandant[$mandat->mandantPartyId][] = $mandat;
        }

        if ($parMandant === []) {
            return [];
        }

        $ids = array_keys($parMandant);
        $cartes = $this->parties->contactCards($ids);
        $comptes = $this->parties->payoutAccounts($ids, $jour);
        $devise = $this->organisations->currency();
        $soldes = $this->lecteur->ownerFundsCutoverAt() === null ? null : $this->agregats->allOwnerFunds($devise);
        $lotsParMandant = [];

        foreach ($parMandant as $mandant => $mandats) {
            $lotsParMandant[$mandant] = [];

            foreach ($mandats as $mandat) {
                foreach (MandateState::isRunning($mandat, $jour) ? MandateState::unitIds($mandat, $jour) : [] as $lot) {
                    $lotsParMandant[$mandant][$lot] = $lot;
                }
            }
        }

        $faits = $this->locations->of(array_values(array_unique(array_merge(...array_values(array_map(array_values(...), $lotsParMandant))))), $jour);
        $lignes = [];

        foreach ($parMandant as $mandant => $mandats) {
            $etats = array_map(fn (MandateRecordData $m): string => MandateState::of($m, $jour), $mandats);
            $enCours = array_values(array_filter($mandats, fn (MandateRecordData $m): bool => MandateState::isRunning($m, $jour)));
            usort($enCours, fn (MandateRecordData $a, MandateRecordData $b): int => [$a->endsOn, $a->reference] <=> [$b->endsOn, $b->reference]);
            $principal = $enCours[0] ?? $mandats[count($mandats) - 1];
            $lots = array_values(array_filter(array_map(fn (string $id): ?AgencyUnitData => $faits[$id] ?? null, array_values($lotsParMandant[$mandant]))));
            $dette = Amount::sum(array_map(fn (AgencyUnitData $l) => $l->debt?->amount, $lots), $devise);
            $jours = array_filter(array_map(fn (MandateRecordData $m): ?int => MandateState::term($m, $jour)?->payoutDay, $enCours));

            $lignes[] = new MandantRowData(
                party: $cartes[$mandant],
                state: match (true) {
                    $cartes[$mandant]->isArchived => 'archived',
                    in_array('to_renew', $etats, true) => 'to_renew',
                    $enCours !== [] => 'active',
                    in_array('draft', $etats, true) => 'draft',
                    default => 'archived',
                },
                mandateStates: array_values(array_unique($etats)),
                runningCount: count($enCours),
                mainMandate: $principal,
                endDate: MandateState::endDate($principal),
                units: $lots,
                monthlyRent: Amount::sum(array_map(fn (AgencyUnitData $l) => $l->rent, $lots), $devise),
                payable: $soldes === null ? null : ($soldes[$mandant]->payable ?? Amount::sum([], $devise)),
                debt: $dette->isPositive() ? $dette : null,
                ibanLast4: ($comptes[$mandant] ?? null)?->last4,
                payoutDay: $jours === [] ? null : min($jours),
            );
        }

        return $lignes;
    }
}
