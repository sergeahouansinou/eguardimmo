<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Portfolio;

use App\Modules\Catalog\Enums\LeaseComponentSemantic;
use App\Modules\Leases\Data\LeaseTermLineData;
use App\Modules\Leases\Data\OccupancyData;
use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Leases\PublicApi\LeaseParticipants;
use App\Modules\Leases\PublicApi\LeaseSchedule;
use App\Modules\Mandates\Enums\MandateStatus;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\Data\PortfolioUnitData;
use App\Modules\Rent\PublicApi\RentLedger;
use App\Modules\Reporting\Data\PortfolioDebtData;
use App\Modules\Reporting\Data\PortfolioMandateData;
use App\Modules\Reporting\Data\PortfolioRentData;
use App\Modules\Reporting\Data\PortfolioRowData;
use App\Modules\Reporting\Queries\Cards\AgencyAlertsCard;
use Carbon\CarbonImmutable;

/**
 * Compose les lignes du parc en lectures groupées : le nombre de requêtes ne dépend pas du nombre de lots.
 */
final readonly class PortfolioRows
{
    private const int PAGE_IMPAYES = 500;

    public function __construct(
        private MandateDirectory $mandats,
        private LeaseDirectory $baux,
        private LeaseParticipants $participants,
        private LeaseSchedule $echeancier,
        private PartyDirectory $parties,
        private RentLedger $loyers,
    ) {}

    /**
     * @param  list<PortfolioUnitData>  $lots
     * @param  bool  $unSeulLot  restreint la lecture des impayés au bail du lot (fiche)
     * @return list<PortfolioRowData>
     */
    public function of(array $lots, CarbonImmutable $jour, bool $unSeulLot = false): array
    {
        $ids = array_map(fn (PortfolioUnitData $lot): string => $lot->unit->id, $lots);
        $occupations = $this->occupations($ids, $jour);
        $idsBaux = array_values(array_unique(array_map(fn (OccupancyData $o): string => $o->leaseId, $occupations)));
        $baux = [];

        foreach ($this->baux->findMany($idsBaux) as $bail) {
            $baux[$bail->id] = $bail;
        }

        $locataires = $this->participants->tenantsAtMany($idsBaux, $jour);
        $lignes = $this->echeancier->linesBetweenMany($idsBaux, $jour, $jour);
        $couvertures = $this->mandats->coveringUnits($ids, $jour);
        $mandats = $this->mandats->findMany(array_values(array_unique(array_map(fn ($c): string => $c->mandateId, $couvertures))));
        $idsParties = array_map(fn ($c): string => $c->mandantPartyId, array_values($couvertures));

        foreach ($locataires as $liste) {
            foreach ($liste as $ligne) {
                $idsParties[] = $ligne->partyId;
            }
        }

        $parties = $this->parties->findMany(array_values(array_unique($idsParties)));
        $impayes = match (true) {
            $idsBaux === [] => [],
            $unSeulLot => $this->debts($jour, $idsBaux[0]),
            default => $this->debts($jour, null),
        };
        $limite = $jour->addDays(AgencyAlertsCard::RENEWAL_DAYS)->toDateString();

        return array_map(function (PortfolioUnitData $lot) use ($occupations, $baux, $locataires, $lignes, $couvertures, $mandats, $parties, $impayes, $jour, $limite): PortfolioRowData {
            $occupation = $occupations[$lot->unit->id] ?? null;
            $bail = $occupation === null ? null : $baux[$occupation->leaseId];
            $principal = $occupation !== null && $occupation->isMain;
            $couverture = $couvertures[$lot->unit->id] ?? null;
            $mandat = null;

            if ($couverture !== null) {
                $dernierJour = $mandats[$couverture->mandateId]->endDate;
                $fin = CarbonImmutable::parse($dernierJour)->addDay()->toDateString();
                $mandat = new PortfolioMandateData(
                    $couverture,
                    $parties[$couverture->mandantPartyId]->displayName,
                    $dernierJour,
                    $couverture->status === MandateStatus::Active && $fin >= $jour->toDateString() && $fin <= $limite,
                );
            }

            $noms = [];

            foreach ($bail === null ? [] : ($locataires[$bail->id] ?? []) as $ligne) {
                $noms[$ligne->partyId] = $parties[$ligne->partyId]->displayName;
            }

            return new PortfolioRowData(
                unit: $lot,
                lease: $bail,
                isMainUnit: $principal,
                tenants: $noms,
                mandate: $mandat,
                rent: $bail !== null && $principal ? $this->rent($lignes[$bail->id] ?? []) : null,
                debt: $bail !== null && $principal ? ($impayes[$bail->id] ?? null) : null,
                underNotice: $bail !== null && $bail->noticeReceivedOn !== null && $bail->noticeReceivedOn <= $jour->toDateString(),
            );
        }, $lots);
    }

    /**
     * @param  list<string>  $ids
     * @return array<string, OccupancyData> par lot, la ligne principale d'abord
     */
    private function occupations(array $ids, CarbonImmutable $jour): array
    {
        $occupations = [];

        foreach ($this->baux->occupancyAt($ids, $jour) as $occupation) {
            if (! isset($occupations[$occupation->unitId]) || $occupation->isMain) {
                $occupations[$occupation->unitId] = $occupation;
            }
        }

        return $occupations;
    }

    /**
     * @param  list<LeaseTermLineData>  $lignes
     */
    private function rent(array $lignes): ?PortfolioRentData
    {
        if ($lignes === []) {
            return null;
        }

        $zero = $lignes[0]->amount->multiply(0);
        $loyer = $zero;
        $charges = $zero;
        $taxe = $zero;
        $depot = null;

        foreach ($lignes as $ligne) {
            if ($ligne->semantic === LeaseComponentSemantic::Deposit) {
                $depot = ($depot ?? $zero)->add($ligne->amount);

                continue;
            }

            if (in_array($ligne->semantic, [LeaseComponentSemantic::Rent, LeaseComponentSemantic::RentSupplement], true)) {
                $loyer = $loyer->add($ligne->amount);
            } else {
                $charges = $charges->add($ligne->amount);
            }

            $taxe = $taxe->add($ligne->amount->multiply($ligne->vatBp)->divide(10000));
        }

        return new PortfolioRentData($loyer, $charges, $taxe, $depot);
    }

    /**
     * Échéances échues et non soldées, reste dû lu au grand livre par Rent, regroupées par bail.
     *
     * @return array<string, PortfolioDebtData>
     */
    private function debts(CarbonImmutable $jour, ?string $bail): array
    {
        $parBail = [];
        $apres = null;

        do {
            $page = $this->loyers->unpaidInstallments($jour, $bail, $apres, self::PAGE_IMPAYES);

            foreach ($page as $echeance) {
                $apres = $echeance->installmentId;

                if ($echeance->outstanding->isPositive()) {
                    $parBail[$echeance->leaseId][] = $echeance;
                }
            }
        } while (count($page) === self::PAGE_IMPAYES);

        return array_map(function (array $echeances) use ($jour): PortfolioDebtData {
            $total = $echeances[0]->outstanding;
            $ancienne = $echeances[0]->dueDate;

            foreach (array_slice($echeances, 1) as $echeance) {
                $total = $total->add($echeance->outstanding);
                $ancienne = min($ancienne, $echeance->dueDate);
            }

            return new PortfolioDebtData($total, $ancienne, (int) CarbonImmutable::parse($ancienne)->diffInDays($jour), count($echeances));
        }, $parBail);
    }
}
