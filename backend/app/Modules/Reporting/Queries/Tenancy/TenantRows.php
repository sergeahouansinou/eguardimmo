<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Tenancy;

use App\Modules\Leases\Enums\LeasePartyRole;
use App\Modules\Leases\Enums\LeasePhase;
use App\Modules\Parties\Data\PartyContactCardData;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Rent\Data\UnpaidInstallmentData;
use App\Modules\Reporting\Data\LeaseCardData;
use App\Modules\Reporting\Data\TenancyLineData;
use App\Modules\Reporting\Data\TenantRowData;
use Carbon\CarbonImmutable;

/**
 * Un locataire par partie : son bail principal, sa dette et sa situation sur l'ensemble de ses baux.
 */
final readonly class TenantRows
{
    private const array ORDRE = ['notice' => 0, 'running' => 1, 'upcoming' => 2];

    public function __construct(
        private PartyDirectory $parties,
        private TenancyFacts $faits,
        private LeaseBook $carnet,
    ) {}

    /**
     * @param  array<string, LeaseCardData>  $baux
     * @param  list<string>  $autres  parties sans bail à ajouter
     * @return list<TenantRowData>
     */
    public function of(array $baux, CarbonImmutable $today, array $autres = [], ?string $seule = null): array
    {
        $lignes = [];

        foreach ($baux as $id => $carte) {
            foreach ($carte->lines as $ligne) {
                if ($ligne->role === LeasePartyRole::Tenant->value && ($seule === null || $ligne->partyId === $seule)) {
                    $lignes[$ligne->partyId][$id][] = $ligne;
                }
            }
        }

        foreach ($autres as $id) {
            $lignes[$id] ??= [];
        }

        $fiches = $this->parties->contactCards(array_map(strval(...), array_keys($lignes)));
        $suivis = $this->faits->followUps();
        $resultat = [];

        foreach ($lignes as $partie => $parBail) {
            if (isset($fiches[$partie])) {
                $resultat[] = $this->row((string) $partie, $fiches[$partie], $parBail, $baux, $suivis, $today);
            }
        }

        return $resultat;
    }

    /**
     * @param  array<string, list<TenancyLineData>>  $parBail
     * @param  array<string, LeaseCardData>  $baux
     * @param  array<string, list<string>>  $suivis
     */
    private function row(string $partie, PartyContactCardData $fiche, array $parBail, array $baux, array $suivis, CarbonImmutable $today): TenantRowData
    {
        $jour = $today->toDateString();
        $signes = [];
        $vivants = [];
        $impayes = [];
        $suivi = [];
        $depuis = null;

        foreach ($parBail as $id => $siennes) {
            $carte = $baux[$id];

            if ($carte->phase === LeasePhase::Draft) {
                continue;
            }

            $signes[$id] = $carte;
            $suivi = [...$suivi, ...($suivis[$id] ?? [])];

            foreach ($siennes as $ligne) {
                $depuis = $depuis === null ? $ligne->validFrom : min($depuis, $ligne->validFrom);

                if ($carte->phase !== LeasePhase::Ended && ($ligne->validTo === null || $ligne->validTo > $jour)) {
                    $vivants[$id] = $carte;
                }
            }

            foreach ($carte->unpaid as $echeance) {
                if ($this->concerne($partie, $echeance, $siennes)) {
                    $impayes[$echeance->installmentId] = $echeance;
                }
            }
        }

        $principaux = $vivants === [] ? $signes : $vivants;
        uasort($principaux, fn (LeaseCardData $a, LeaseCardData $b): int => [self::ORDRE[$a->phase->value] ?? 3, $b->lease->startsOn] <=> [self::ORDRE[$b->phase->value] ?? 3, $a->lease->startsOn]);
        $principal = $principaux === [] ? null : reset($principaux);
        $dette = $this->carnet->debt(array_values($impayes), $today);

        return new TenantRowData(
            party: $fiche,
            lease: $principal,
            leaseIds: array_map(strval(...), array_keys($parBail)),
            since: $depuis,
            state: match (true) {
                $signes === [] => 'without_lease',
                $vivants === [] => 'former',
                $dette !== null => 'unpaid',
                $principal?->phase === LeasePhase::Notice => 'notice',
                $principal?->phase === LeasePhase::Upcoming => 'upcoming',
                default => 'up_to_date',
            },
            debt: $dette,
            followUps: array_values(array_unique($suivi)),
        );
    }

    /**
     * Une échéance concerne un locataire s'il en est le payeur ou s'il occupait le bail sur sa période.
     *
     * @param  list<TenancyLineData>  $lignes
     */
    private function concerne(string $partie, UnpaidInstallmentData $echeance, array $lignes): bool
    {
        if ($echeance->partyId === $partie) {
            return true;
        }

        foreach ($lignes as $ligne) {
            if ($ligne->validFrom <= $echeance->periodEnd && ($ligne->validTo === null || $ligne->validTo > $echeance->periodStart)) {
                return true;
            }
        }

        return false;
    }
}
