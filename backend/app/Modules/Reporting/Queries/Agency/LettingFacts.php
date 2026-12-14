<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Agency;

use App\Modules\Catalog\Enums\LeaseComponentSemantic;
use App\Modules\Leases\Data\LeaseTermLineData;
use App\Modules\Leases\Data\OccupancyData;
use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Leases\PublicApi\LeaseParticipants;
use App\Modules\Leases\PublicApi\LeaseSchedule;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Modules\Rent\PublicApi\RentLedger;
use App\Modules\Reporting\Data\AgencyDebtData;
use App\Modules\Reporting\Data\AgencyUnitData;
use Carbon\CarbonImmutable;
use Money\Money;

/**
 * Location du jour de plusieurs lots en lectures groupées : bail, locataires, loyer contractuel charges et TVA comprises, impayés.
 */
final readonly class LettingFacts
{
    private const int PAGE_IMPAYES = 500;

    public function __construct(
        private UnitDirectory $lots,
        private LeaseDirectory $baux,
        private LeaseParticipants $participants,
        private LeaseSchedule $echeancier,
        private PartyDirectory $parties,
        private RentLedger $loyers,
    ) {}

    /**
     * @param  list<string>  $unitIds
     * @return array<string, AgencyUnitData> par identifiant de lot
     */
    public function of(array $unitIds, CarbonImmutable $jour): array
    {
        if ($unitIds === []) {
            return [];
        }

        $lots = $this->lots->findMany($unitIds);
        $occupations = [];

        foreach ($this->baux->occupancyAt($unitIds, $jour) as $occupation) {
            if (! isset($occupations[$occupation->unitId]) || $occupation->isMain) {
                $occupations[$occupation->unitId] = $occupation;
            }
        }

        $idsBaux = array_values(array_unique(array_map(fn (OccupancyData $o): string => $o->leaseId, $occupations)));
        $locataires = $this->participants->tenantsAtMany($idsBaux, $jour);
        $lignes = $this->echeancier->linesBetweenMany($idsBaux, $jour, $jour);
        $idsParties = [];

        foreach ($locataires as $liste) {
            foreach ($liste as $ligne) {
                $idsParties[] = $ligne->partyId;
            }
        }

        $noms = $this->parties->findMany(array_values(array_unique($idsParties)));
        $impayes = $idsBaux === [] ? [] : $this->debts($jour);
        $faits = [];

        foreach ($lots as $id => $lot) {
            $occupation = $occupations[$id] ?? null;
            $locatairesDuBail = [];

            foreach ($occupation === null ? [] : ($locataires[$occupation->leaseId] ?? []) as $ligne) {
                $locatairesDuBail[$ligne->partyId] = $noms[$ligne->partyId]->displayName;
            }

            $principal = $occupation !== null && $occupation->isMain;
            $faits[$id] = new AgencyUnitData(
                unit: $lot,
                leaseId: $occupation?->leaseId,
                leaseReference: $occupation?->leaseReference,
                tenants: $locatairesDuBail,
                rent: $principal ? $this->rent($lignes[$occupation->leaseId] ?? []) : null,
                debt: $principal ? ($impayes[$occupation->leaseId] ?? null) : null,
            );
        }

        return $faits;
    }

    /**
     * @param  list<LeaseTermLineData>  $lignes
     */
    private function rent(array $lignes): ?Money
    {
        $total = null;

        foreach ($lignes as $ligne) {
            if ($ligne->semantic === LeaseComponentSemantic::Deposit) {
                continue;
            }

            $avecTaxe = $ligne->amount->add($ligne->amount->multiply($ligne->vatBp)->divide(10000));
            $total = $total === null ? $avecTaxe : $total->add($avecTaxe);
        }

        return $total;
    }

    /**
     * Échéances échues et non soldées, reste dû lu au grand livre par Rent, regroupées par bail.
     *
     * @return array<string, AgencyDebtData>
     */
    private function debts(CarbonImmutable $jour): array
    {
        $parBail = [];
        $apres = null;

        do {
            $page = $this->loyers->unpaidInstallments($jour, null, $apres, self::PAGE_IMPAYES);

            foreach ($page as $echeance) {
                $apres = $echeance->installmentId;

                if ($echeance->outstanding->isPositive()) {
                    $parBail[$echeance->leaseId][] = $echeance;
                }
            }
        } while (count($page) === self::PAGE_IMPAYES);

        return array_map(function (array $echeances) use ($jour): AgencyDebtData {
            $total = $echeances[0]->outstanding;
            $ancienne = $echeances[0]->dueDate;

            foreach (array_slice($echeances, 1) as $echeance) {
                $total = $total->add($echeance->outstanding);
                $ancienne = min($ancienne, $echeance->dueDate);
            }

            return new AgencyDebtData($total, $ancienne, (int) CarbonImmutable::parse($ancienne)->diffInDays($jour), count($echeances));
        }, $parBail);
    }
}
