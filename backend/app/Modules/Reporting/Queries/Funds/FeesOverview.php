<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Funds;

use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\OwnerFunds\Data\MandateFeePeriodData;
use App\Modules\OwnerFunds\Data\UnitFeeData;
use App\Modules\OwnerFunds\PublicApi\OwnerFeeDirectory;
use App\Modules\Reporting\Support\AgencyShape;
use App\Modules\Reporting\Support\Amount;
use Carbon\CarbonImmutable;

/**
 * Honoraires d'un mois ou d'une année, une ligne par mandat.
 */
final readonly class FeesOverview
{
    public function __construct(
        private OwnerFeeDirectory $honoraires,
        private FundsMandants $mandants,
        private OrganizationDirectory $organisations,
    ) {}

    /**
     * @return array<string, mixed>
     */
    public function of(CarbonImmutable $from, CarbonImmutable $to, CarbonImmutable $today): array
    {
        $devise = $this->organisations->currency();
        $montant = fn (?int $v): ?array => $v === null ? null : Amount::minor($v, $devise);
        $mandants = $this->mandants->all($today);
        $mandats = $this->honoraires->between($from, $to, $today);
        $lignes = [];

        foreach ($mandats as $m) {
            $mandant = $mandants[$m->mandantPartyId] ?? null;

            if ($mandant === null) {
                continue;
            }

            $bareme = $m->term;
            $lignes[] = [
                'mandant' => AgencyShape::mandant($mandant->party),
                'mandate' => ['id' => $m->mandateId, 'reference' => $m->reference],
                'unit_count' => count(array_filter($m->units, fn (UnitFeeData $u): bool => $u->unitId !== '')),
                'term' => $bareme === null ? null : [
                    'kind' => $bareme->feeKind->value,
                    'basis_points' => $bareme->feeBasisPoints,
                    'flat_amount' => $montant($bareme->feeFlatAmount),
                    'base' => $bareme->feeBase?->value,
                    'tax_mode' => $bareme->feeTaxMode->value,
                    'minimum' => $montant($bareme->feeMinimumAmount),
                    'payout_day' => $bareme->payoutDay,
                ],
                'last_month_called' => $montant($m->lastMonthCalled),
                'called' => $montant($m->called),
                'collected' => $montant($m->collected),
                'fees_net' => $montant($m->net),
                'fees_tax' => $montant($m->tax),
                'fees' => $montant($m->net === null ? null : $m->net + $m->tax),
                'fees_on_uncollected' => $montant($m->uncollectedFees),
                'uncollected_units' => count(array_filter($m->units, fn (UnitFeeData $u): bool => $u->called > $u->collected)),
                'source' => $m->source,
                'scheduled_on' => $mandant->scheduledOn,
            ];
        }

        usort($lignes, fn (array $a, array $b): int => strnatcasecmp($a['mandant']['display_name'], $b['mandant']['display_name']));
        $total = fn (string $cle): int => array_sum(array_map(fn (array $l): int => $l[$cle]['amount'] ?? 0, $lignes));
        $connus = ! in_array(null, array_column($lignes, 'fees'), true);
        $resteConnu = ! in_array(null, array_column($lignes, 'fees_on_uncollected'), true);

        return [
            'from' => $from->toDateString(),
            'to' => $to->toDateString(),
            'currency' => $devise->getCode(),
            'available' => $this->honoraires->isActive(),
            'tax_rate_pcm' => $this->honoraires->vatRatePcm($today),
            'rows' => $lignes,
            'totals' => [
                'collected' => $montant($total('collected')),
                'fees' => $montant($connus ? $total('fees') : null),
                'fees_net' => $montant($connus ? $total('fees_net') : null),
                'fees_tax' => $montant($connus ? $total('fees_tax') : null),
                'fees_on_uncollected' => $montant($resteConnu ? $total('fees_on_uncollected') : null),
                'mandants' => count(array_unique(array_map(fn (array $l): string => $l['mandant']['id'], $lignes))),
                'units' => array_sum(array_column($lignes, 'unit_count')),
                'uncollected_units' => array_sum(array_column($lignes, 'uncollected_units')),
            ],
            'schedule' => $this->schedule($mandats),
        ];
    }

    /**
     * Barème le plus répandu parmi les mandats listés.
     *
     * @param  list<MandateFeePeriodData>  $mandats
     * @return array{kind: string, basis_points: int|null, base: string|null, tax_mode: string, matching: int, total: int}|null
     */
    private function schedule(array $mandats): ?array
    {
        $groupes = [];

        foreach ($mandats as $m) {
            if ($m->term !== null) {
                $forme = ['kind' => $m->term->feeKind->value, 'basis_points' => $m->term->feeBasisPoints, 'base' => $m->term->feeBase?->value, 'tax_mode' => $m->term->feeTaxMode->value];
                $cle = implode('|', array_map(strval(...), $forme));
                $groupes[$cle] ??= [...$forme, 'matching' => 0];
                $groupes[$cle]['matching']++;
            }
        }

        if ($groupes === []) {
            return null;
        }

        uasort($groupes, fn (array $a, array $b): int => $b['matching'] <=> $a['matching']);
        $principal = $groupes[array_key_first($groupes)];

        return [...$principal, 'total' => array_sum(array_column($groupes, 'matching'))];
    }
}
