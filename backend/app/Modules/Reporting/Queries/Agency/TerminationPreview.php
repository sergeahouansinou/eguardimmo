<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Agency;

use App\Modules\Accounting\PublicApi\LedgerAggregates;
use App\Modules\Accounting\PublicApi\LedgerReader;
use App\Modules\Mandates\Data\MandateRecordData;
use App\Modules\Mandates\Enums\ErrorCode;
use App\Modules\Mandates\Enums\MandateStatus;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\OwnerFunds\PublicApi\OwnerPayoutDirectory;
use App\Modules\Reporting\Data\AgencyUnitData;
use App\Modules\Reporting\Support\AgencyShape;
use App\Modules\Reporting\Support\Amount;
use App\Modules\Reporting\Support\MandateState;
use App\Modules\Reporting\Support\PayoutShape;
use Carbon\CarbonImmutable;

/**
 * Conséquences d'une résiliation, sans rien écrire : baux concernés, dettes, dépôts détenus, dernier reversement.
 */
final readonly class TerminationPreview
{
    public function __construct(
        private MandateDirectory $mandats,
        private LettingFacts $locations,
        private LedgerReader $lecteur,
        private LedgerAggregates $agregats,
        private OwnerPayoutDirectory $reversements,
        private OrganizationDirectory $organisations,
    ) {}

    /**
     * @return array<string, mixed>
     */
    public function of(string $mandateId, ?string $noticeGivenOn, ?string $effectiveOn, CarbonImmutable $jour): array
    {
        $mandant = $this->mandats->find($mandateId)->mandantPartyId;
        $mandat = array_values(array_filter($this->mandats->records($mandant), fn (MandateRecordData $m): bool => $m->id === $mandateId))[0];

        if ($mandat->isArchived || ! in_array($mandat->status, [MandateStatus::Active, MandateStatus::Suspended], true)) {
            throw ErrorCode::MandateNotRunning->problem();
        }

        $preavis = $noticeGivenOn ?? $jour->toDateString();
        $dernierJour = MandateState::endDate($mandat);
        $auPlusTot = min($dernierJour, CarbonImmutable::parse($preavis)->addMonthsNoOverflow($mandat->noticeMonths)->subDay()->toDateString());
        $effet = $effectiveOn ?? $auPlusTot;
        $devise = $this->organisations->currency();
        $lots = array_values($this->locations->of(MandateState::unitIds($mandat, $jour), $jour));
        usort($lots, fn (AgencyUnitData $a, AgencyUnitData $b): int => strnatcmp($a->unit->reference, $b->unit->reference));
        $loues = [];

        foreach ($lots as $lot) {
            if ($lot->leaseId !== null) {
                $loues[$lot->leaseId][] = $lot;
            }
        }

        $depots = $this->agregats->depositsByLeases(array_keys($loues), $devise);
        $baux = [];

        foreach ($loues as $bail => $duBail) {
            $baux[] = [
                'id' => $bail,
                'reference' => $duBail[0]->leaseReference,
                'units' => array_map(AgencyShape::unit(...), $duBail),
                'tenants' => AgencyShape::tenants($duBail[0]),
                'overdue' => Amount::of(Amount::sum(array_map(fn (AgencyUnitData $l) => $l->debt?->amount, $duBail), $devise)),
                'deposit_held' => Amount::of($depots[$bail]),
            ];
        }

        $jourDuMois = MandateState::term($mandat, $jour)?->payoutDay;
        $enAttente = array_values(array_filter($this->reversements->history($mandant, 100)->items, fn ($r): bool => $r->status === 'pending'));

        return [
            'mandate' => ['id' => $mandat->id, 'reference' => $mandat->reference, 'end_date' => $dernierJour],
            'notice_months' => $mandat->noticeMonths,
            'notice_given_on' => $preavis,
            'earliest_effective_on' => $auPlusTot,
            'effective_on' => $effet,
            'fees_due_until' => $effet,
            'final_payout_on' => $jourDuMois === null ? null : MandateState::nextPayout($jourDuMois, CarbonImmutable::parse($effet)->addDay()),
            'leases' => $baux,
            'totals' => [
                'lease_count' => count($baux),
                'overdue' => Amount::of(Amount::sum(array_map(fn (AgencyUnitData $l) => $l->debt?->amount, $lots), $devise)),
                'deposits_held' => Amount::of(Amount::sum(array_values($depots), $devise)),
            ],
            'payable' => $this->lecteur->ownerFundsCutoverAt() === null ? null : Amount::of($this->agregats->ownerFunds([$mandant], $devise)[$mandant]->payable),
            'pending_payouts' => array_map(PayoutShape::of(...), $enAttente),
        ];
    }
}
