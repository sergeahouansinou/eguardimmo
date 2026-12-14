<?php

declare(strict_types=1);

namespace App\Modules\Tax\Queries;

use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Tax\Enums\SummaryScope;
use App\Modules\Tax\Enums\SummaryStatus;
use App\Modules\Tax\Jurisdictions\RentalIncomeRulesRegistry;
use App\Modules\Tax\Models\TaxSummary;
use App\Shared\Http\ListWindow;
use Carbon\CarbonImmutable;

/**
 * Relevés fiscaux d'une année, un par mandant : montants lus dans les relevés figés, jamais recalculés ici.
 */
final readonly class MandantOverview
{
    public function __construct(
        private Summaries $releves,
        private MandateDirectory $mandats,
        private PartyDirectory $parties,
        private OrganizationDirectory $organisation,
        private RentalIncomeRulesRegistry $registre,
    ) {}

    /**
     * @param  array{year: int|null, tab: string, q: string|null, state: string|null, sort: string, direction: string|null, page: int, per_page: int}  $f
     * @return array{data: list<array<string, mixed>>, meta: array<string, mixed>}
     */
    public function of(array $f, CarbonImmutable $today): array
    {
        $annee = $f['year'] ?? $today->year - 1;
        $devise = $this->organisation->currency()->getCode();
        $lignes = $this->rows($annee);
        $m = fn (int $montant): array => ['amount' => $montant, 'currency' => $devise];
        $onglets = [
            'all' => $lignes,
            'to_check' => array_values(array_filter($lignes, fn (array $l): bool => $l['state'] === 'to_check')),
            'sent' => array_values(array_filter($lignes, fn (array $l): bool => $l['state'] === 'sent')),
        ];
        $retenues = array_values(array_filter($onglets[$f['tab']], fn (array $l): bool => ($f['state'] === null || $l['state'] === $f['state'])
            && ListWindow::found([$l['name']], $f['q'])));
        $cle = fn (array $l): int|string|null => match ($f['sort']) {
            'gross' => $l['gross'],
            'deductible' => $l['deductible'],
            'net' => $l['net'],
            default => $l['name'],
        };
        $descendant = $f['direction'] === 'desc';
        usort($retenues, fn (array $a, array $b): int => ListWindow::compare($cle($a), $cle($b), $descendant) ?: strcmp($a['mandant_id'], $b['mandant_id']));
        $fenetre = ListWindow::page($retenues, $f['page'], $f['per_page'], $today->toDateString());
        $calcules = array_values(array_filter($lignes, fn (array $l): bool => $l['gross'] !== null));
        $annees = array_values(array_unique([$today->year - 1, ...array_map(intval(...), TaxSummary::query()->where('scope', SummaryScope::Mandant->value)->distinct()->pluck('income_year')->all())]));
        rsort($annees);

        return [
            'data' => array_map(fn (array $l): array => [
                'mandant' => ['id' => $l['mandant_id'], 'name' => $l['name']],
                'statement' => $l['statement_id'] === null ? null : ['id' => $l['statement_id'], 'status' => $l['status'], 'lock_version' => $l['lock_version']],
                'gross' => $l['gross'] === null ? null : $m($l['gross']),
                'deductible' => $l['deductible'] === null ? null : $m($l['deductible']),
                'net' => $l['net'] === null ? null : $m($l['net']),
                'regime' => $l['regime'],
                'micro_eligible' => $l['micro_eligible'],
                'warnings_count' => $l['warnings'],
                'state' => $l['state'],
            ], $fenetre['rows']),
            'meta' => [
                ...$fenetre['meta'],
                'year' => $annee,
                'years' => $annees,
                'tabs' => array_map(count(...), $onglets),
                'kpis' => [
                    'gross' => ['amount' => $m((int) array_sum(array_column($calcules, 'gross'))), 'mandants' => count($calcules)],
                    'deductible' => ['amount' => $m((int) array_sum(array_column($calcules, 'deductible')))],
                    'ready' => ['count' => count(array_filter($lignes, fn (array $l): bool => $l['state'] === 'ready'))],
                    'to_check' => ['count' => count($onglets['to_check']), 'warnings' => (int) array_sum(array_column($onglets['to_check'], 'warnings'))],
                    'to_generate' => ['count' => count(array_filter($lignes, fn (array $l): bool => $l['state'] === 'to_generate'))],
                ],
            ],
        ];
    }

    /**
     * @return list<array{mandant_id: string, name: string|null, statement_id: string|null, status: string|null, lock_version: int|null, gross: int|null, deductible: int|null, net: int|null, regime: string|null, micro_eligible: bool|null, warnings: int, state: string}>
     */
    private function rows(int $annee): array
    {
        $debut = CarbonImmutable::parse(sprintf('%04d-01-01', $annee));
        $releves = [];

        foreach ($this->releves->listing(SummaryScope::Mandant, $annee)->where('status', '!=', SummaryStatus::Superseded->value)->get() as $releve) {
            $releves[(string) $releve->mandant_party_id] ??= $releve;
        }

        $ids = array_keys($releves);

        foreach ($this->mandats->coverageDuring($debut, $debut->endOfYear()) as $couverture) {
            $ids[] = $couverture->mandantPartyId;
        }

        $ids = array_values(array_unique($ids));

        if ($ids === []) {
            return [];
        }

        $personnes = $this->parties->findMany($ids);
        $exclus = $this->registre->for($this->organisation->country())->unsupportedTaxpayerKinds();
        $lignes = [];

        foreach ($ids as $id) {
            $releve = $releves[$id] ?? null;
            $partie = $personnes[$id] ?? null;
            $instantane = $releve === null ? [] : $releve->snapshot;
            $totaux = array_column($instantane['totals'] ?? [], 'rounded', 'code');
            $alertes = count($instantane['warnings'] ?? []);
            $micro = $instantane['micro'] ?? null;
            $lignes[] = [
                'mandant_id' => $id,
                'name' => $partie?->displayName,
                'statement_id' => $releve?->id,
                'status' => $releve?->status->value,
                'lock_version' => $releve?->lock_version,
                'gross' => isset($totaux[215]) ? (int) $totaux[215] : null,
                'deductible' => isset($totaux[261]) ? (int) $totaux[261] : null,
                'net' => isset($totaux[263]) ? (int) $totaux[263] : null,
                'regime' => $releve === null ? null : 'real_2044',
                'micro_eligible' => $micro === null ? null : (int) $micro['gross_receipts'] <= (int) $micro['threshold'],
                'warnings' => $alertes,
                'state' => match (true) {
                    $releve?->status === SummaryStatus::Published => 'sent',
                    $releve !== null => $alertes > 0 ? 'to_check' : 'ready',
                    $partie !== null && in_array($partie->kind->value, $exclus, true) => 'unsupported',
                    default => 'to_generate',
                },
            ];
        }

        return $lignes;
    }
}
