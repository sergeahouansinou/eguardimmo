<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Funds;

use App\Modules\Accounting\PublicApi\LedgerAggregates;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\OwnerFunds\Data\MandateFeePeriodData;
use App\Modules\OwnerFunds\Data\PayoutLineData;
use App\Modules\OwnerFunds\Enums\ErrorCode;
use App\Modules\OwnerFunds\PublicApi\OwnerClosingDirectory;
use App\Modules\OwnerFunds\PublicApi\OwnerFeeDirectory;
use App\Modules\OwnerFunds\PublicApi\OwnerPayoutDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Reporting\Support\AgencyShape;
use App\Modules\Reporting\Support\Amount;
use Carbon\CarbonImmutable;

/**
 * Lot de virements enrichi : bénéficiaires, fonds du mois du lot et contrôles. Lecture seule.
 */
final readonly class BatchSummary
{
    private const array TRANSFERS = ['included', 'pending', 'paid'];

    public function __construct(
        private OwnerPayoutDirectory $reversements,
        private OwnerFeeDirectory $honoraires,
        private FundsMandants $mandants,
        private PartyDirectory $parties,
        private LedgerAggregates $grandLivre,
        private OwnerClosingDirectory $controles,
        private OrganizationDirectory $organisations,
    ) {}

    /**
     * @return array<string, mixed>
     */
    public function of(string $batchId, ?CarbonImmutable $month, CarbonImmutable $today): array
    {
        $lot = $this->reversements->batch($batchId) ?? throw ErrorCode::BatchNotFound->problem();
        $devise = $this->organisations->currency();
        $mandants = $this->mandants->all($today);
        $virements = array_values(array_filter($lot->lines, fn (PayoutLineData $l): bool => in_array($l->status, self::TRANSFERS, true)));
        $ids = array_values(array_unique(array_map(fn (PayoutLineData $l): string => $l->mandantPartyId, $lot->lines)));
        $cartes = $ids === [] ? [] : $this->parties->contactCards($ids);
        $comptes = $ids === [] ? [] : $this->parties->payoutAccounts($ids, $today);
        $delai = (int) config('owner_funds.account_cooling_days');
        $enVirement = array_map(fn (PayoutLineData $l): string => $l->mandantPartyId, $virements);
        $lots = 0;
        $enVigueur = 0;
        $aRenouveler = 0;
        $verifies = 0;
        $dates = [];

        foreach ($virements as $l) {
            $mandant = $mandants[$l->mandantPartyId] ?? null;
            $compte = $comptes[$l->mandantPartyId] ?? null;
            $lots += count($mandant->unitIds ?? []);
            $enVigueur += ($mandant->unitIds ?? []) === [] ? 0 : 1;
            $aRenouveler += $mandant?->toRenew === true ? 1 : 0;
            $verifies += $compte !== null && $compte->bankAccountId === $l->bankAccountId && $compte->recordedAt->lessThanOrEqualTo($today->subDays($delai)) ? 1 : 0;
            $mandant?->scheduledOn === null || $dates[] = $mandant->scheduledOn;
        }

        $mois = $month ?? $lot->createdAt->startOfMonth();
        $encaisse = array_sum(array_map(
            fn (MandateFeePeriodData $m): int => in_array($m->mandantPartyId, $enVirement, true) ? $m->collected : 0,
            $this->honoraires->between($mois, $mois->endOfMonth()->startOfDay(), $today),
        ));
        $couverture = $this->grandLivre->trustCoverage($devise);
        $tiers = $this->controles->trustAccount();
        $brouillon = $lot->status === 'draft';

        return [
            'batch' => [
                'id' => $lot->id,
                'number' => $lot->number,
                'status' => $lot->status,
                'lock_version' => $lot->lockVersion,
                'second_approver_required' => $lot->secondApproverRequired,
                'created_at' => $lot->createdAt->toIso8601String(),
                'validated_at' => $lot->validatedAt?->toIso8601String(),
            ],
            'currency' => $devise->getCode(),
            'scheduled_on' => $dates === [] ? null : min($dates),
            'items' => array_map(fn (PayoutLineData $l): array => [
                'id' => $l->id,
                'mandant' => AgencyShape::mandant($cartes[$l->mandantPartyId]),
                'mandates' => $mandants[$l->mandantPartyId]->mandates ?? [],
                'unit_count' => count($mandants[$l->mandantPartyId]->unitIds ?? []),
                'bank_last4' => $l->bankLast4,
                'label' => $lot->number === null ? null : 'Reversement '.$lot->number,
                'net' => Amount::minor($l->net, $devise),
                'fees_settled' => Amount::minor($l->feesSettled, $devise),
                'status' => $l->status,
                'exclusion_reason' => $l->exclusionReason,
            ], $lot->lines),
            'counts' => ['transfers' => count($virements), 'mandants' => count($virements), 'units' => $lots],
            'totals' => [
                'net' => Amount::minor(array_sum(array_map(fn (PayoutLineData $l): int => $l->net, $virements)), $devise),
                'fees_settled' => $brouillon ? null : Amount::minor(array_sum(array_map(fn (PayoutLineData $l): int => $l->feesSettled, $virements)), $devise),
            ],
            'funds' => [
                'month' => $mois->format('Y-m'),
                'collected' => Amount::minor($encaisse, $devise),
                'trust_account_last4' => $tiers?->last4,
                'trust_bank' => Amount::of($couverture->trustBank),
                'required' => Amount::of($couverture->required),
                'surplus' => Amount::of($couverture->surplus),
            ],
            'controls' => [
                'bank_accounts' => ['ok' => $verifies, 'total' => count($virements)],
                'mandates' => ['in_force' => $enVigueur, 'total' => count($virements), 'to_renew' => $aRenouveler],
                'funds' => ['covered' => $couverture->covered],
            ],
        ];
    }
}
