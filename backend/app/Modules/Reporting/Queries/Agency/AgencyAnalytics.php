<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Agency;

use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\Enums\SourceType;
use App\Modules\Accounting\PublicApi\LedgerAggregates;
use App\Modules\Charges\PublicApi\DeclaredExpenses;
use App\Modules\Leases\Data\LeaseData;
use App\Modules\Leases\Data\OccupiedPeriodData;
use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Mandates\Data\MandateSpanData;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\Data\UnitData;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Modules\Reporting\Enums\ErrorCode;
use App\Modules\Reporting\Support\Agency\MandateScope;
use App\Modules\Reporting\Support\Finance\Amounts;
use App\Modules\Reporting\Support\Finance\Months;
use Carbon\CarbonImmutable;
use Money\Currency;

/**
 * Indicateurs du portefeuille sous mandat : loyers encaissés sur les comptes locataires, dépenses à la charge des mandants
 * (fournisseurs, dépenses avancées ou déclarées, hors honoraires), recouvrement, relocation et occupation.
 */
final readonly class AgencyAnalytics
{
    public const int UNITS_MAX = 2000;

    private const int LOOKBACK_MONTHS = 36;

    public function __construct(
        private MandateDirectory $mandats,
        private UnitDirectory $lots,
        private LeaseDirectory $baux,
        private LedgerAggregates $grandLivre,
        private DeclaredExpenses $declarees,
        private PartyDirectory $parties,
        private OrganizationDirectory $organisations,
    ) {}

    /**
     * @return array{from: string, to: string, currency: string, kpis: array<string, mixed>, months: list<array<string, mixed>>, occupancy: array<string, mixed>, mandants: list<array{mandant_id: string, name: string|null, unit_count: int, revenue: array{amount: int, currency: string}, expenses: array{amount: int, currency: string}, net: array{amount: int, currency: string}}>, facets: array<string, mixed>}
     */
    public function of(CarbonImmutable $from, CarbonImmutable $to, ?string $mandant, ?string $property, CarbonImmutable $today): array
    {
        $devise = $this->organisations->currency();
        $code = $devise->getCode();
        $avant = $from->subMonthsNoOverflow(12);
        $couvertures = $this->mandats->coverageDuring($avant, $to);
        $unites = $this->units($couvertures);
        $perimetre = new MandateScope(array_values(array_filter($couvertures, fn (MandateSpanData $c): bool => ($mandant === null || $c->mandantPartyId === $mandant)
            && ($property === null || ($unites[$c->unitId] ?? null)?->propertyId === $property))));

        $ids = $perimetre->unitIds();
        $lointain = $from->subMonthsNoOverflow(self::LOOKBACK_MONTHS);
        $finOccupation = $to->max($today)->addDay();
        $periodes = $this->baux->occupiedBetween($ids, $lointain, $finOccupation);
        $bauxLus = $this->leases($periodes);

        $encaisse = $this->collected($perimetre, $devise, $from, $to);
        $anterieur = array_sum(array_column($this->collected($perimetre, $devise, $avant, $to->subMonthsNoOverflow(12)), 'amount'));
        $depenses = $this->expenses($perimetre, $devise, $from, $to, $couvertures, $mandant, $property);
        $totalEncaisse = array_sum(array_column($encaisse, 'amount'));
        $totalDepenses = array_sum(array_column($depenses, 'amount'));
        $appele = $this->called($perimetre, $devise, $from, $to);
        $du = array_sum(array_map(fn ($solde): int => max(0, Amounts::minor($solde)), $this->grandLivre->dueByLeases(array_keys($bauxLus), $devise, $today)));
        $nombres = $perimetre->unitCounts($from->toDateString(), $to->toDateString());

        return [
            'from' => $from->toDateString(),
            'to' => $to->toDateString(),
            'currency' => $code,
            'kpis' => [
                'rent_collected' => Amounts::view($totalEncaisse, $code),
                'rent_collected_change_bp' => $anterieur > 0 ? Amounts::basisPoints($totalEncaisse - $anterieur, $anterieur) : null,
                'expenses' => Amounts::view($totalDepenses, $code),
                'expense_ratio_bp' => $totalEncaisse > 0 ? Amounts::basisPoints($totalDepenses, $totalEncaisse) : null,
                'collection_rate_bp' => $appele > 0 ? Amounts::basisPoints($totalEncaisse, $appele) : null,
                'outstanding' => Amounts::view($du, $code),
                'reletting' => $this->reletting($periodes, $from, $to),
            ],
            'months' => array_map(fn (string $mois): array => [
                'month' => $mois,
                'rent_collected' => Amounts::view($this->sum($encaisse, 'month', $mois), $code),
                'expenses' => Amounts::view($this->sum($depenses, 'month', $mois), $code),
            ], Months::between($from, $to->addDay())),
            'occupancy' => $this->occupancy($perimetre, $periodes, $bauxLus, $to->min($today)->toDateString()),
            'mandants' => $this->mandantRows($nombres, $encaisse, $depenses, $code),
            'facets' => $this->facets($couvertures, $unites, $from->toDateString(), $to->toDateString()),
        ];
    }

    /**
     * @param  list<MandateSpanData>  $couvertures
     * @return array<string, UnitData>
     */
    private function units(array $couvertures): array
    {
        $ids = array_values(array_unique(array_map(fn (MandateSpanData $c): string => $c->unitId, $couvertures)));

        if (count($ids) > self::UNITS_MAX) {
            throw ErrorCode::FinanceTooLarge->problem();
        }

        $unites = [];

        foreach ($this->lots->findMany($ids) as $lot) {
            $unites[$lot->id] = $lot;
        }

        return $unites;
    }

    /**
     * @param  list<OccupiedPeriodData>  $periodes
     * @return array<string, LeaseData>
     */
    private function leases(array $periodes): array
    {
        $baux = [];

        foreach ($this->baux->findMany(array_values(array_unique(array_map(fn (OccupiedPeriodData $p): string => $p->leaseId, $periodes)))) as $bail) {
            $baux[$bail->id] = $bail;
        }

        return $baux;
    }

    /**
     * @return list<array{mandant: string, month: string, amount: int}>
     */
    private function collected(MandateScope $perimetre, Currency $devise, CarbonImmutable $from, CarbonImmutable $to): array
    {
        $encaissements = $this->grandLivre->tenantCollections($devise, $from, $to);
        $avances = array_values(array_unique(array_map(fn ($e): string => $e->leaseId, array_filter($encaissements, fn ($e): bool => $e->unitId === null))));
        $principaux = [];

        foreach ($this->baux->findMany($avances) as $bail) {
            $principaux[$bail->id] = $bail->units[0]->unitId ?? null;
        }

        $lignes = [];

        foreach ($encaissements as $e) {
            $lot = $e->unitId ?? $principaux[$e->leaseId] ?? null;
            $mandant = $lot === null ? null : $perimetre->mandantForMonth($lot, $e->month);

            if ($mandant !== null) {
                $lignes[] = ['mandant' => $mandant, 'month' => $e->month, 'amount' => Amounts::minor($e->amount)];
            }
        }

        return $lignes;
    }

    private function called(MandateScope $perimetre, Currency $devise, CarbonImmutable $from, CarbonImmutable $to): int
    {
        $total = 0;

        foreach ($this->grandLivre->movements([AccountRole::TenantReceivable], $devise, $from, $to, null, null, [SourceType::Installment]) as $m) {
            if ($m->unitId !== null && $perimetre->mandantForMonth($m->unitId, $m->month) !== null) {
                $total += Amounts::minor($m->debit) - Amounts::minor($m->credit);
            }
        }

        return $total;
    }

    /**
     * Une dépense sans lot n'a pas d'immeuble au grand livre : elle ne compte que sans filtre d'immeuble.
     *
     * @param  list<MandateSpanData>  $couvertures
     * @return list<array{mandant: string, month: string, amount: int}>
     */
    private function expenses(MandateScope $perimetre, Currency $devise, CarbonImmutable $from, CarbonImmutable $to, array $couvertures, ?string $mandant, ?string $property): array
    {
        $mandants = [];

        foreach ($couvertures as $c) {
            if (($mandant === null || $c->mandantPartyId === $mandant) && $c->from <= $to->toDateString() && $c->to >= $from->toDateString()) {
                $mandants[$c->mandantPartyId] = true;
            }
        }

        $rattacher = function (?string $lot, ?string $partie, string $mois) use ($perimetre, $mandants, $property): ?string {
            if ($lot !== null) {
                return $perimetre->mandantForMonth($lot, $mois);
            }

            return $property === null && $partie !== null && isset($mandants[$partie]) ? $partie : null;
        };
        $lignes = [];

        foreach ($this->grandLivre->movements([AccountRole::OwnerPayable], $devise, $from, $to, array_keys($mandants), null, [SourceType::SupplierAllocation, SourceType::Expense]) as $m) {
            $beneficiaire = $rattacher($m->unitId, $m->partyId, $m->month);

            if ($beneficiaire !== null) {
                $lignes[] = ['mandant' => $beneficiaire, 'month' => $m->month, 'amount' => Amounts::minor($m->debit) - Amounts::minor($m->credit)];
            }
        }

        foreach ($this->declarees->between($from, $to->addDay()) as $d) {
            $mois = substr($d->date, 0, 7);
            $beneficiaire = $d->amount->getCurrency()->equals($devise) ? $rattacher($d->unitId, $d->mandantPartyId, $mois) : null;

            if ($beneficiaire !== null) {
                $lignes[] = ['mandant' => $beneficiaire, 'month' => $mois, 'amount' => Amounts::minor($d->amount)];
            }
        }

        return $lignes;
    }

    /**
     * Délai entre la fin d'une occupation et l'entrée du bail suivant sur le même lot, pour les entrées de la période.
     *
     * @param  list<OccupiedPeriodData>  $periodes
     * @return array{average_days: int|null, count: int}
     */
    private function reletting(array $periodes, CarbonImmutable $from, CarbonImmutable $to): array
    {
        $parLot = [];

        foreach ($periodes as $p) {
            $parLot[$p->unitId][] = $p;
        }

        $delais = [];

        foreach ($parLot as $occupations) {
            usort($occupations, fn (OccupiedPeriodData $a, OccupiedPeriodData $b): int => $a->from <=> $b->from);
            $fin = null;
            $bail = null;

            foreach ($occupations as $p) {
                if ($fin !== null && $p->leaseId !== $bail && $p->from >= $fin && $p->from >= $from->toDateString() && $p->from <= $to->toDateString()) {
                    $delais[] = (int) CarbonImmutable::parse($fin)->diffInDays(CarbonImmutable::parse($p->from));
                }

                if ($p->to !== null && ($fin === null || $p->to > $fin)) {
                    $fin = $p->to;
                    $bail = $p->leaseId;
                }
            }
        }

        return ['average_days' => $delais === [] ? null : Amounts::divide(array_sum($delais), count($delais)), 'count' => count($delais)];
    }

    /**
     * @param  list<OccupiedPeriodData>  $periodes
     * @param  array<string, LeaseData>  $baux
     * @return array{on: string, units: int, occupied: int, notice: int, vacant: int, rate_bp: int|null}
     */
    private function occupancy(MandateScope $perimetre, array $periodes, array $baux, string $date): array
    {
        $etats = array_fill_keys($perimetre->unitsOn($date), 'vacant');

        foreach ($periodes as $p) {
            if (isset($etats[$p->unitId]) && $p->from <= $date && ($p->to === null || $p->to > $date)) {
                $recu = ($baux[$p->leaseId] ?? null)?->noticeReceivedOn;
                $etats[$p->unitId] = $recu !== null && $recu <= $date ? 'notice' : 'occupied';
            }
        }

        $nombres = array_count_values($etats) + ['occupied' => 0, 'notice' => 0, 'vacant' => 0];
        $total = count($etats);

        return [
            'on' => $date,
            'units' => $total,
            'occupied' => $nombres['occupied'],
            'notice' => $nombres['notice'],
            'vacant' => $nombres['vacant'],
            'rate_bp' => $total === 0 ? null : Amounts::basisPoints($nombres['occupied'] + $nombres['notice'], $total),
        ];
    }

    /**
     * @param  array<string, int>  $nombres
     * @param  list<array{mandant: string, month: string, amount: int}>  $encaisse
     * @param  list<array{mandant: string, month: string, amount: int}>  $depenses
     * @return list<array{mandant_id: string, name: string|null, unit_count: int, revenue: array{amount: int, currency: string}, expenses: array{amount: int, currency: string}, net: array{amount: int, currency: string}}>
     */
    private function mandantRows(array $nombres, array $encaisse, array $depenses, string $devise): array
    {
        $noms = $this->partyNames(array_keys($nombres));
        $lignes = [];

        foreach ($nombres as $id => $lots) {
            $revenus = $this->sum($encaisse, 'mandant', $id);
            $charges = $this->sum($depenses, 'mandant', $id);
            $lignes[] = [
                'mandant_id' => $id,
                'name' => $noms[$id] ?? null,
                'unit_count' => $lots,
                'revenue' => Amounts::view($revenus, $devise),
                'expenses' => Amounts::view($charges, $devise),
                'net' => Amounts::view($revenus - $charges, $devise),
            ];
        }

        usort($lignes, fn (array $a, array $b): int => [$b['revenue']['amount'], $a['name']] <=> [$a['revenue']['amount'], $b['name']]);

        return $lignes;
    }

    /**
     * @param  list<MandateSpanData>  $couvertures
     * @param  array<string, UnitData>  $unites
     * @return array{mandants: list<array{id: string, name: string|null}>, properties: list<array{id: string, name: string, city: string}>}
     */
    private function facets(array $couvertures, array $unites, string $from, string $to): array
    {
        $mandants = [];
        $immeubles = [];

        foreach ($couvertures as $c) {
            if ($c->from > $to || $c->to < $from) {
                continue;
            }

            $mandants[$c->mandantPartyId] = true;
            $lot = $unites[$c->unitId] ?? null;

            if ($lot !== null) {
                $immeubles[$lot->propertyId] = ['id' => $lot->propertyId, 'name' => $lot->propertyName, 'city' => $lot->address['city']];
            }
        }

        $noms = $this->partyNames(array_keys($mandants));
        $listeMandants = array_map(fn (string $id): array => ['id' => $id, 'name' => $noms[$id] ?? null], array_keys($mandants));
        usort($listeMandants, fn (array $a, array $b): int => $a['name'] <=> $b['name']);
        $listeImmeubles = array_values($immeubles);
        usort($listeImmeubles, fn (array $a, array $b): int => [$a['name'], $a['id']] <=> [$b['name'], $b['id']]);

        return ['mandants' => $listeMandants, 'properties' => $listeImmeubles];
    }

    /**
     * @param  list<string>  $ids
     * @return array<string, string>
     */
    private function partyNames(array $ids): array
    {
        $noms = [];

        foreach ($this->parties->findMany($ids) as $partie) {
            $noms[$partie->id] = $partie->displayName;
        }

        return $noms;
    }

    /**
     * @param  list<array{mandant: string, month: string, amount: int}>  $lignes
     */
    private function sum(array $lignes, string $cle, string $valeur): int
    {
        return array_sum(array_column(array_filter($lignes, fn (array $l): bool => $l[$cle] === $valeur), 'amount'));
    }
}
