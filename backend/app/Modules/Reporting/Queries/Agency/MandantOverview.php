<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Agency;

use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\Enums\SourceType;
use App\Modules\Accounting\PublicApi\LedgerAggregates;
use App\Modules\Accounting\PublicApi\LedgerReader;
use App\Modules\Mandates\Data\MandateRecordData;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\OwnerFunds\PublicApi\OwnerPayoutDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Reporting\Data\AgencyUnitData;
use App\Modules\Reporting\Enums\ErrorCode;
use App\Modules\Reporting\Support\AgencyShape;
use App\Modules\Reporting\Support\Amount;
use App\Modules\Reporting\Support\MandateState;
use App\Modules\Reporting\Support\PayoutShape;
use Carbon\CarbonImmutable;
use Money\Currency;

/**
 * Fiche d'un mandant : KPI du mois, lots confiés, mandats, reversements, impayés et pièces.
 */
final readonly class MandantOverview
{
    private const array APPELES = [AccountRole::OwnerRentCalled, AccountRole::OwnerChargesCalled, AccountRole::OwnerVatCalled];

    private const int MAX_PAYOUTS = 100;

    public function __construct(
        private MandateDirectory $mandats,
        private PartyDirectory $parties,
        private LettingFacts $locations,
        private LedgerReader $lecteur,
        private LedgerAggregates $agregats,
        private OwnerPayoutDirectory $reversements,
        private AgencyDocuments $documents,
        private OrganizationDirectory $organisations,
    ) {}

    /**
     * @return array<string, mixed>
     */
    public function of(string $mandantPartyId, CarbonImmutable $jour, bool $avecPieces): array
    {
        $mandats = $this->mandats->records($mandantPartyId);

        if ($mandats === []) {
            throw ErrorCode::MandantNotFound->problem();
        }

        $partie = $this->parties->contactCards([$mandantPartyId])[$mandantPartyId];
        $compte = $this->parties->payoutAccounts([$mandantPartyId], $jour)[$mandantPartyId] ?? null;
        $devise = $this->organisations->currency();
        $enCours = array_values(array_filter($mandats, fn (MandateRecordData $m): bool => MandateState::isRunning($m, $jour)));
        $mandatDuLot = [];

        foreach ($enCours as $mandat) {
            foreach (MandateState::unitIds($mandat, $jour) as $lot) {
                $mandatDuLot[$lot] = $mandat;
            }
        }

        $lots = array_values($this->locations->of(array_keys($mandatDuLot), $jour));
        usort($lots, fn (AgencyUnitData $a, AgencyUnitData $b): int => strnatcmp($a->unit->reference, $b->unit->reference));
        $encaisses = $this->collected($mandantPartyId, $devise, $jour);
        $historique = $this->reversements->history($mandantPartyId, self::MAX_PAYOUTS);
        $documents = $this->documents->of($mandats, $avecPieces, $mandantPartyId);
        $debiteurs = array_values(array_filter($lots, fn (AgencyUnitData $l): bool => $l->debt !== null));
        $depuis = array_map(fn (MandateRecordData $m): string => $m->signedOn ?? $m->startsOn, array_values(array_filter($mandats, fn (MandateRecordData $m): bool => MandateState::of($m, $jour) !== 'draft')));
        $honoraires = $this->reversements->feeEstimate($mandantPartyId, $jour);

        return [
            'mandant' => [
                ...AgencyShape::mandant($partie),
                'phone' => $partie->phone,
                'address' => $partie->address,
                'since' => $depuis === [] ? null : min($depuis),
                'iban_last4' => $compte?->last4,
            ],
            'counts' => [
                'units' => count($lots),
                'mandates' => count($mandats),
                'payouts' => $historique->total,
                'documents' => count($documents),
            ],
            'month' => [
                'month' => $jour->format('Y-m'),
                'called' => Amount::minor($this->called($mandantPartyId, $devise, $jour), $devise),
                'collected' => Amount::minor(array_sum($encaisses), $devise),
                'fees_estimate' => $honoraires === null ? null : [
                    'net' => Amount::minor($honoraires->net, $devise),
                    'tax' => Amount::minor($honoraires->tax, $devise),
                    'total' => Amount::minor($honoraires->gross, $devise),
                    'minimum_applied' => $honoraires->minimumApplied,
                ],
            ],
            'payable' => $this->payable($mandantPartyId, $devise, $enCours, $jour),
            'overdue' => [
                'total' => Amount::of(Amount::sum(array_map(fn (AgencyUnitData $l) => $l->debt?->amount, $debiteurs), $devise)),
                'items' => array_map(fn (AgencyUnitData $l): array => [
                    'unit' => AgencyShape::unit($l),
                    'lease' => ['id' => $l->leaseId, 'reference' => $l->leaseReference],
                    'tenants' => AgencyShape::tenants($l),
                    ...(array) AgencyShape::debt($l->debt),
                ], $debiteurs),
            ],
            'units' => array_map(fn (AgencyUnitData $l): array => [
                ...AgencyShape::letting($l),
                'mandate' => ['id' => $mandatDuLot[$l->unit->id]->id, 'reference' => $mandatDuLot[$l->unit->id]->reference],
                'collected' => Amount::minor($encaisses[$l->unit->id] ?? 0, $devise),
            ], $lots),
            'mandates' => array_map(fn (MandateRecordData $m): array => [
                'id' => $m->id,
                'reference' => $m->reference,
                'state' => MandateState::of($m, $jour),
                'start_date' => $m->startsOn,
                'end_date' => MandateState::endDate($m),
                'unit_count' => count(MandateState::unitIds($m, $jour)),
                'fee' => MandateState::fee($m, $jour),
                'payout_day' => MandateState::term($m, $jour)?->payoutDay,
            ], array_reverse($mandats)),
            'payouts' => array_map(PayoutShape::of(...), $historique->items),
            'documents' => $documents,
        ];
    }

    /**
     * Encaissements du mois à ce jour pour ce mandant, par lot.
     *
     * @return array<string, int>
     */
    private function collected(string $mandantPartyId, Currency $devise, CarbonImmutable $jour): array
    {
        $parLot = [];

        foreach ($this->agregats->collections(self::APPELES, $devise, $jour->startOfMonth(), $jour) as $mouvement) {
            if ($mouvement->partyId === $mandantPartyId) {
                $lot = $mouvement->unitId ?? '';
                $parLot[$lot] = ($parLot[$lot] ?? 0) + (int) $mouvement->amount->getAmount();
            }
        }

        return $parLot;
    }

    private function called(string $mandantPartyId, Currency $devise, CarbonImmutable $jour): int
    {
        $total = 0;

        foreach ($this->agregats->movements(self::APPELES, $devise, $jour->startOfMonth(), $jour->endOfMonth()->startOfDay(), [$mandantPartyId], null, [SourceType::Installment]) as $m) {
            $total += (int) $m->credit->getAmount() - (int) $m->debit->getAmount();
        }

        return $total;
    }

    /**
     * @param  list<MandateRecordData>  $enCours
     * @return array<string, mixed>|null null tant que les fonds des mandants ne sont pas actifs
     */
    private function payable(string $mandantPartyId, Currency $devise, array $enCours, CarbonImmutable $jour): ?array
    {
        if ($this->lecteur->ownerFundsCutoverAt() === null) {
            return null;
        }

        $solde = $this->agregats->ownerFunds([$mandantPartyId], $devise)[$mandantPartyId];
        $jours = array_filter(array_map(fn (MandateRecordData $m): ?int => MandateState::term($m, $jour)?->payoutDay, $enCours));

        return [
            'amount' => Amount::of($solde->payable),
            'in_transit' => Amount::of($solde->inTransit),
            'next_payout_on' => $jours === [] ? null : MandateState::nextPayout(min($jours), $jour),
        ];
    }
}
