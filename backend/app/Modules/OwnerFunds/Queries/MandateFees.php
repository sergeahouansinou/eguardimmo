<?php

declare(strict_types=1);

namespace App\Modules\OwnerFunds\Queries;

use App\Modules\Accounting\Data\CollectionMovementData;
use App\Modules\Accounting\Data\MovementData;
use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\Enums\SourceType;
use App\Modules\Accounting\PublicApi\LedgerAggregates;
use App\Modules\Accounting\PublicApi\LedgerReader;
use App\Modules\Invoicing\PublicApi\ManagementFeeInvoices;
use App\Modules\Mandates\Data\MandateFeeScheduleData;
use App\Modules\Mandates\Data\MandateFeeTermData;
use App\Modules\Mandates\Enums\FeeKind;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\OwnerFunds\Data\FeeSegmentData;
use App\Modules\OwnerFunds\Data\MandateFeePeriodData;
use App\Modules\OwnerFunds\Data\UnitFeeData;
use App\Modules\OwnerFunds\Models\FeeStatement;
use App\Modules\OwnerFunds\Support\FeeCalculator;
use App\Modules\OwnerFunds\Support\FeeMovements;
use Carbon\CarbonImmutable;
use Money\Currency;
use Money\Money;

/**
 * Honoraires d'une période, mois par mois : le relevé posé fait foi, sinon le barème de la facturation est appliqué à
 * l'encaissé. Lecture seule, sur des données chargées une fois.
 */
final readonly class MandateFees
{
    private const array ROLES = [AccountRole::OwnerRentCalled, AccountRole::OwnerChargesCalled, AccountRole::OwnerVatCalled];

    public function __construct(
        private LedgerAggregates $agregats,
        private LedgerReader $lecteur,
        private MandateDirectory $mandats,
        private FeeMovements $mouvements,
        private FeeCalculator $calcul,
        private ManagementFeeInvoices $factures,
        private OrganizationDirectory $organisations,
    ) {}

    public function isActive(): bool
    {
        return $this->lecteur->ownerFundsCutoverAt() !== null;
    }

    public function vatRatePcm(CarbonImmutable $date): int
    {
        return $this->factures->vatRatePcm($date);
    }

    /**
     * @return list<MandateFeePeriodData>
     */
    public function between(CarbonImmutable $from, CarbonImmutable $to, CarbonImmutable $today, ?string $mandantPartyId): array
    {
        $activation = $this->lecteur->ownerFundsCutoverAt();

        if ($activation === null) {
            return [];
        }

        $debut = $from->max($activation->startOfMonth());

        if ($debut->greaterThan($to)) {
            return [];
        }

        $devise = $this->organisations->currency();
        $mandats = [];

        foreach ($this->mandats->feeSchedules($to->toDateString()) as $mandat) {
            if ($mandantPartyId === null || $mandat->mandantPartyId === $mandantPartyId) {
                $mandats[$mandat->mandantPartyId][] = $mandat;
            }
        }

        $encaisses = [];

        foreach ($this->agregats->collections(self::ROLES, $devise, $debut, $to) as $m) {
            $mandat = $this->mouvements->mandateOf($m->unitId, $m->date, $mandats[$m->partyId] ?? []);

            if ($mandat !== null) {
                $encaisses[$mandat->mandateId][substr($m->date, 0, 7)][] = $m;
            }
        }

        $appeles = [];

        foreach ($this->agregats->movements(self::ROLES, $devise, $debut, $to, $mandantPartyId === null ? null : [$mandantPartyId], null, [SourceType::Installment]) as $m) {
            $fin = CarbonImmutable::parse($m->month.'-01')->endOfMonth()->toDateString();
            $mandat = $m->partyId === null ? null : $this->mouvements->mandateOf($m->unitId, min($fin, $to->toDateString()), $mandats[$m->partyId] ?? []);

            if ($mandat !== null) {
                $appeles[$mandat->mandateId][$m->month][] = $m;
            }
        }

        $releves = [];

        foreach (FeeStatement::query()->where('period_start', '>=', $debut->startOfMonth()->toDateString())->where('period_start', '<=', $to->toDateString())->get() as $releve) {
            $releves[$releve->mandate_id][$releve->period_start->format('Y-m')] = $releve;
        }

        $taux = $this->factures->vatRatePcm($today);
        $resultats = [];

        foreach ($mandats as $parMandant) {
            foreach ($parMandant as $mandat) {
                $id = $mandat->mandateId;

                if (! isset($encaisses[$id]) && ! isset($appeles[$id]) && ! isset($releves[$id])) {
                    continue;
                }

                $resultats[] = $this->period($mandat, $debut, $to, $encaisses[$id] ?? [], $appeles[$id] ?? [], $releves[$id] ?? [], $taux, $devise);
            }
        }

        return $resultats;
    }

    /**
     * @param  array<string, list<CollectionMovementData>>  $encaisses  par mois
     * @param  array<string, list<MovementData>>  $appeles  par mois
     * @param  array<string, FeeStatement>  $releves  par mois
     */
    private function period(MandateFeeScheduleData $mandat, CarbonImmutable $from, CarbonImmutable $to, array $encaisses, array $appeles, array $releves, int $taux, Currency $devise): MandateFeePeriodData
    {
        $net = 0;
        $taxe = 0;
        $connu = true;
        $sources = [];
        $appelesParLot = [];
        $encaissesParLot = [];
        $dates = [];
        $netParLot = [];
        $taxeParLot = [];
        $dernierAppel = 0;

        for ($mois = $from->startOfMonth(); $mois->lessThanOrEqualTo($to); $mois = $mois->addMonth()) {
            $cle = $mois->format('Y-m');
            $dernierJour = $mois->endOfMonth()->startOfDay()->min($to);
            $mouvements = $encaisses[$cle] ?? [];
            $appel = 0;
            $parLot = [];

            foreach ($appeles[$cle] ?? [] as $m) {
                $montant = (int) $m->credit->getAmount() - (int) $m->debit->getAmount();
                $unite = $m->unitId ?? '';
                $appelesParLot[$unite][$m->role->value] = ($appelesParLot[$unite][$m->role->value] ?? 0) + $montant;
                $appel += $m->role === AccountRole::OwnerVatCalled ? 0 : $montant;
            }

            $dernierAppel = $appel > 0 ? $appel : $dernierAppel;

            foreach ($mouvements as $m) {
                $unite = $m->unitId ?? '';
                $montant = (int) $m->amount->getAmount();
                $encaissesParLot[$unite][$m->role->value] = ($encaissesParLot[$unite][$m->role->value] ?? 0) + $montant;
                $dates[$unite] = max($dates[$unite] ?? '', $m->date);
                $parLot[$unite][$m->role->value] = ($parLot[$unite][$m->role->value] ?? 0) + $montant;
            }

            $releve = $releves[$cle] ?? null;
            $honoraires = $releve === null
                ? $this->computed($mandat, $mouvements, $dernierJour, $taux, $devise)
                : [(int) $releve->fee_net->getAmount(), (int) $releve->tax_amount->getAmount()];

            if ($releve !== null || $mouvements !== []) {
                $sources[$releve === null ? 'estimate' : 'statement'] = true;
            }

            if ($honoraires === null) {
                $connu = false;

                continue;
            }

            $net += $honoraires[0];
            $taxe += $honoraires[1];
            $base = $mandat->terms === [] ? null : $this->mouvements->termAt($mandat, $dernierJour->toDateString())->feeBase?->value;
            $poids = array_map(fn (array $roles): int => max(0, $this->base($roles, $base)), $parLot);

            foreach ($this->allocate($honoraires[0], $poids, $devise) as $unite => $part) {
                $netParLot[$unite] = ($netParLot[$unite] ?? 0) + $part;
            }

            foreach ($this->allocate($honoraires[1], $poids, $devise) as $unite => $part) {
                $taxeParLot[$unite] = ($taxeParLot[$unite] ?? 0) + $part;
            }
        }

        $bareme = $mandat->terms === [] ? null : $this->mouvements->termAt($mandat, $to->toDateString());
        $unites = [];

        foreach (array_keys($appelesParLot + $encaissesParLot) as $id) {
            $appele = $appelesParLot[$id] ?? [];
            $encaisse = $encaissesParLot[$id] ?? [];
            $unites[] = new UnitFeeData(
                (string) $id,
                array_sum($appele),
                array_sum($encaisse),
                $dates[$id] ?? null,
                $connu ? ($netParLot[$id] ?? 0) : null,
                $connu ? ($taxeParLot[$id] ?? 0) : null,
                $this->onUncollected($bareme, $appele, $encaisse, $taux, $devise),
            );
        }

        $restes = array_map(fn (UnitFeeData $u): ?int => $u->uncollectedFees, $unites);

        return new MandateFeePeriodData(
            $mandat->mandateId,
            $mandat->reference,
            $mandat->mandantPartyId,
            array_sum(array_map(fn (UnitFeeData $u): int => $u->called, $unites)),
            array_sum(array_map(fn (UnitFeeData $u): int => $u->collected, $unites)),
            $dernierAppel,
            $connu ? $net : null,
            $connu ? $taxe : null,
            in_array(null, $restes, true) ? null : (int) array_sum($restes),
            count($sources) > 1 ? 'mixed' : (string) (array_key_first($sources) ?? 'estimate'),
            $bareme,
            $unites,
        );
    }

    /**
     * @param  list<CollectionMovementData>  $mouvements
     * @return array{0: int, 1: int}|null hors taxe et taxe ; null si la base manque au barème
     */
    private function computed(MandateFeeScheduleData $mandat, array $mouvements, CarbonImmutable $dernierJour, int $taux, Currency $devise): ?array
    {
        $segments = $this->mouvements->segments($mandat, array_values(array_filter($mouvements, fn (CollectionMovementData $m): bool => $m->role !== AccountRole::OwnerVatCalled)), $dernierJour);

        if ($segments === null) {
            return [0, 0];
        }

        foreach ($segments as $segment) {
            if (($segment->rent !== 0 || $segment->charges !== 0) && $segment->term->feeBase === null) {
                return null;
            }
        }

        $resultat = $this->calcul->compute($segments, $taux, $devise);

        return [$resultat->net, $resultat->tax];
    }

    /**
     * Pourcentage seul, sans minimum ni forfait, dans le mode de taxe du barème.
     *
     * @param  array<string, int>  $appele  par rôle
     * @param  array<string, int>  $encaisse  par rôle
     */
    private function onUncollected(?MandateFeeTermData $bareme, array $appele, array $encaisse, int $taux, Currency $devise): ?int
    {
        $reste = [];

        foreach ($appele as $role => $montant) {
            $reste[$role] = max(0, $montant - ($encaisse[$role] ?? 0));
        }

        if (array_sum($reste) === 0) {
            return 0;
        }

        if ($bareme === null || $bareme->feeKind !== FeeKind::Percentage || $bareme->feeBase === null) {
            return null;
        }

        $simple = new MandateFeeTermData($bareme->id, $bareme->validFrom, $bareme->validTo, FeeKind::Percentage, $bareme->feeBasisPoints, null, $bareme->feeBase, 0, $bareme->feeTaxMode);

        return $this->calcul->compute([new FeeSegmentData($simple, $reste[AccountRole::OwnerRentCalled->value] ?? 0, $reste[AccountRole::OwnerChargesCalled->value] ?? 0)], $taux, $devise)->gross;
    }

    /**
     * @param  array<string, int>  $roles
     */
    private function base(array $roles, ?string $base): int
    {
        $loyer = $roles[AccountRole::OwnerRentCalled->value] ?? 0;

        return $base === 'rent' ? $loyer : $loyer + ($roles[AccountRole::OwnerChargesCalled->value] ?? 0);
    }

    /**
     * @param  array<array-key, int>  $poids
     * @return array<array-key, int>
     */
    private function allocate(int $montant, array $poids, Currency $devise): array
    {
        if ($poids === []) {
            return [];
        }

        if (array_sum($poids) === 0) {
            $poids = array_map(fn (): int => 1, $poids);
        }

        return array_combine(array_keys($poids), array_map(fn (Money $part): int => (int) $part->getAmount(), (new Money($montant, $devise))->allocate(array_values($poids))));
    }
}
