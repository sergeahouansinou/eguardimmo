<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Agency;

use App\Modules\Accounting\PublicApi\LedgerAggregates;
use App\Modules\Accounting\PublicApi\LedgerReader;
use App\Modules\Mandates\Data\MandateRecordData;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\OwnerFunds\Data\MandantPayoutHistoryData;
use App\Modules\OwnerFunds\PublicApi\OwnerPayoutDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Reporting\Data\AgencyUnitData;
use App\Modules\Reporting\Support\AgencyShape;
use App\Modules\Reporting\Support\Amount;
use App\Modules\Reporting\Support\MandateState;
use App\Modules\Reporting\Support\PayoutShape;
use Carbon\CarbonImmutable;

/**
 * Ce que la fiche d'un mandat croise avec les autres modules ; les conditions viennent de la fiche du module Mandates.
 */
final readonly class MandateOverview
{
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
    public function of(string $mandateId, CarbonImmutable $jour, bool $avecPieces): array
    {
        $mandant = $this->mandats->find($mandateId)->mandantPartyId;
        $mandat = array_values(array_filter($this->mandats->records($mandant), fn (MandateRecordData $m): bool => $m->id === $mandateId))[0];
        $partie = $this->parties->contactCards([$mandant])[$mandant];
        $compte = $this->parties->payoutAccounts([$mandant], $jour)[$mandant] ?? null;
        $devise = $this->organisations->currency();
        $lots = array_values($this->locations->of(MandateState::unitIds($mandat, $jour), $jour));
        usort($lots, fn (AgencyUnitData $a, AgencyUnitData $b): int => strnatcmp($a->unit->reference, $b->unit->reference));
        $historique = $this->reversements->history($mandant, self::MAX_PAYOUTS);
        $documents = $this->documents->of([$mandat], $avecPieces);
        $evenements = $this->history($mandat, $historique, $jour);
        $identite = $this->organisations->legalIdentity();
        $payable = null;

        if ($this->lecteur->ownerFundsCutoverAt() !== null) {
            $jourDuMois = MandateState::term($mandat, $jour)?->payoutDay;
            $payable = [
                'amount' => Amount::of($this->agregats->ownerFunds([$mandant], $devise)[$mandant]->payable),
                'next_payout_on' => $jourDuMois === null || ! MandateState::isRunning($mandat, $jour) ? null : MandateState::nextPayout($jourDuMois, $jour),
            ];
        }

        $fin = CarbonImmutable::parse($mandat->endsOn);

        return [
            'mandate' => [
                'id' => $mandat->id,
                'reference' => $mandat->reference,
                'state' => MandateState::of($mandat, $jour),
                'start_date' => $mandat->startsOn,
                'end_date' => MandateState::endDate($mandat),
                'months_remaining' => $fin > $jour ? (int) $jour->diffInMonths($fin) : 0,
                'unit_count' => count($lots),
                'monthly_rent' => Amount::of(Amount::sum(array_map(fn (AgencyUnitData $l) => $l->rent, $lots), $devise)),
            ],
            'mandant' => [...AgencyShape::mandant($partie), 'iban_last4' => $compte?->last4, 'payable' => $payable],
            'agency' => [
                'legal_name' => $identite?->legalName,
                'guarantee_provider' => $identite?->guaranteeProvider,
                'professional_card_number' => $identite?->professionalCardNumber,
            ],
            'units' => array_map(AgencyShape::letting(...), $lots),
            'counts' => [
                'units' => count($lots),
                'payouts' => $historique->total,
                'documents' => count($documents),
                'history' => count($evenements),
            ],
            'documents' => $documents,
            'payouts' => array_map(PayoutShape::of(...), $historique->items),
            'history' => $evenements,
        ];
    }

    /**
     * Faits datés du mandat, du plus récent au plus ancien. Les reversements sont ceux du mandant.
     *
     * @return list<array{type: string, date: string, unit_id: string|null, amount: array{amount: int, currency: string}|null, batch_number: string|null}>
     */
    private function history(MandateRecordData $mandat, MandantPayoutHistoryData $reversements, CarbonImmutable $jour): array
    {
        $faits = [];
        $fait = function (string $type, string $date, ?string $lot = null) use (&$faits): void {
            $faits[] = ['type' => $type, 'date' => $date, 'unit_id' => $lot, 'amount' => null, 'batch_number' => null];
        };

        $mandat->signedOn === null || $fait('signed', $mandat->signedOn);

        foreach ($mandat->amendedOn as $date) {
            $fait('amended', $date);
        }

        foreach ($mandat->units as $ligne) {
            $ligne['valid_from'] > $mandat->startsOn && $fait('unit_added', $ligne['valid_from'], $ligne['unit_id']);
            $ligne['valid_to'] !== null && $ligne['valid_to'] < $mandat->endsOn && $fait('unit_ended', $ligne['valid_to'], $ligne['unit_id']);
        }

        $mandat->noticeGivenOn === null || $fait('notice_given', $mandat->noticeGivenOn);
        in_array(MandateState::of($mandat, $jour), ['ended', 'notice'], true) && $fait('end', MandateState::endDate($mandat));

        foreach ($reversements->items as $reversement) {
            if ($reversement->executedOn !== null && $reversement->executedOn >= $mandat->startsOn && $reversement->executedOn < $mandat->endsOn) {
                $faits[] = ['type' => 'payout_executed', 'date' => $reversement->executedOn, 'unit_id' => null, 'amount' => Amount::of($reversement->net), 'batch_number' => $reversement->batchNumber];
            }
        }

        usort($faits, fn (array $a, array $b): int => [$b['date'], $a['type']] <=> [$a['date'], $b['type']]);

        return $faits;
    }
}
