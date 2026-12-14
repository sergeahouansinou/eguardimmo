<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Funds;

use App\Modules\Accounting\PublicApi\LedgerAggregates;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\OwnerFunds\Data\PayoutLineData;
use App\Modules\OwnerFunds\PublicApi\OwnerClosingDirectory;
use App\Modules\OwnerFunds\PublicApi\OwnerPayoutDirectory;
use App\Modules\Reporting\Support\Amount;
use App\Modules\Reporting\Support\ClosingFacts;
use Carbon\CarbonImmutable;

/**
 * Étapes d'une clôture mensuelle avec leurs faits. La clôture elle-même reste l'action d'OwnerFunds.
 */
final readonly class ClosingChecklist
{
    public function __construct(
        private ClosingFacts $faits,
        private LedgerAggregates $grandLivre,
        private OwnerClosingDirectory $cloture,
        private OwnerPayoutDirectory $reversements,
        private FeesOverview $honoraires,
        private PayoutsOverview $aReverser,
        private ReportsBoard $comptesRendus,
        private OrganizationDirectory $organisations,
    ) {}

    /**
     * @return array<string, mixed>
     */
    public function of(CarbonImmutable $month, CarbonImmutable $today): array
    {
        $devise = $this->organisations->currency();
        $fin = $month->endOfMonth()->startOfDay();
        $clos = $this->grandLivre->isClosed($month);
        $motifs = $clos ? [] : $this->cloture->blockers($month);
        $honoraires = $this->honoraires->of($month, $fin, $today);
        $echeances = $this->faits->installments($month);
        $retards = $this->faits->arrears($today);
        $releves = $this->faits->unmatchedStatementLines($month);
        $rendus = $this->comptesRendus->of($month, $fin, $today)['counts'];
        $reversements = $this->aReverser->of($month, $today);
        $vivants = array_values($this->reversements->live());
        $couverture = $this->grandLivre->trustCoverage($devise);
        $tiers = $this->cloture->trustAccount();
        $rapprochement = array_values(array_filter($motifs, fn (string $m): bool => str_starts_with($m, 'bank_')));

        $etapes = [
            'rents_called' => [$echeances['called'] > 0 && $echeances['upcoming'] === 0, [
                'installments' => $echeances['called'],
                'upcoming' => $echeances['upcoming'],
                'amount' => Amount::minor(array_sum(array_map(fn (array $l): int => $l['called']['amount'], $honoraires['rows'])), $devise),
            ]],
            'fees_computed' => [$honoraires['available'] && $honoraires['totals']['fees'] !== null, ['fees' => $honoraires['totals']['fees']]],
            'collections_reconciled' => [$releves === 0 && $rapprochement === [], ['unmatched_lines' => $releves, 'blockers' => $rapprochement]],
            'arrears_followed' => [$retards['leases_without_case'] === 0, $retards],
            'reports_generated' => [$rendus['to_generate'] + $rendus['draft'] === 0, [
                'to_generate' => $rendus['to_generate'],
                'draft' => $rendus['draft'],
                'generated' => $rendus['generated'],
                'published' => $rendus['published'],
            ]],
            'payouts_prepared' => [$reversements['counts']['to_pay'] === 0, [
                'to_prepare' => $reversements['counts']['to_pay'],
                'to_prepare_amount' => $reversements['kpis']['to_pay']['payable'],
                'scheduled_on' => $reversements['kpis']['to_pay']['scheduled_on'],
                'transfers' => count($vivants),
                'transfers_amount' => Amount::minor(array_sum(array_map(fn (PayoutLineData $l): int => $l->net, $vivants)), $devise),
            ]],
            'funds_checked' => [$couverture->covered, [
                'covered' => $couverture->covered,
                'surplus' => Amount::of($couverture->surplus),
                'reconciled_on' => $tiers?->reconciledOn,
            ]],
            'period_locked' => [$clos, ['closed_through' => $this->grandLivre->closedThrough()?->toDateString()]],
        ];

        $liste = array_map(fn (string $cle, array $e): array => ['key' => $cle, 'done' => $e[0], 'facts' => $e[1]], array_keys($etapes), array_values($etapes));

        return [
            'month' => $month->format('Y-m'),
            'currency' => $devise->getCode(),
            'closed' => $clos,
            'ended' => $fin->lessThan($today),
            'closed_through' => $this->grandLivre->closedThrough()?->toDateString(),
            'blockers' => $motifs,
            'progress' => ['done' => count(array_filter($liste, fn (array $e): bool => $e['done'])), 'total' => count($liste)],
            'steps' => $liste,
        ];
    }
}
