<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Funds;

use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\Enums\SourceType;
use App\Modules\Accounting\PublicApi\LedgerAggregates;
use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Leases\PublicApi\LeaseParticipants;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\OwnerFunds\Data\MandantPayoutData;
use App\Modules\OwnerFunds\Data\UnitFeeData;
use App\Modules\OwnerFunds\PublicApi\OwnerFeeDirectory;
use App\Modules\OwnerFunds\PublicApi\OwnerPayoutDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Modules\Reporting\Enums\ErrorCode;
use App\Modules\Reporting\Enums\ReportStatus;
use App\Modules\Reporting\Models\ManagementReport;
use App\Modules\Reporting\Support\AgencyShape;
use App\Modules\Reporting\Support\Amount;
use Carbon\CarbonImmutable;
use Money\Currency;

/**
 * Fiche d'un reversement : détail par lot et calcul du mois.
 */
final readonly class PayoutDetail
{
    private const int PREVIOUS = 4;

    public function __construct(
        private FundsMandants $mandants,
        private OwnerFeeDirectory $honoraires,
        private OwnerPayoutDirectory $reversements,
        private LedgerAggregates $grandLivre,
        private UnitDirectory $lots,
        private LeaseDirectory $baux,
        private LeaseParticipants $participants,
        private PartyDirectory $parties,
        private OrganizationDirectory $organisations,
    ) {}

    /**
     * @return array<string, mixed>
     */
    public function of(string $mandantId, CarbonImmutable $month, CarbonImmutable $today): array
    {
        $mandant = $this->mandants->all($today)[$mandantId] ?? throw ErrorCode::MandantNotFound->problem();
        $devise = $this->organisations->currency();
        $debut = $month->startOfMonth();
        $fin = $month->endOfMonth()->startOfDay();
        $mandats = $this->honoraires->between($debut, $fin, $today, $mandantId);
        $parLot = [];

        foreach ($mandats as $m) {
            foreach ($m->units as $lot) {
                $parLot[$lot->unitId][] = $lot;
            }
        }

        $lignes = $this->lines($parLot, $mandant->unitIds, $fin->min($today), $devise);
        $encaisse = array_sum(array_map(fn (array $l): int => $l['collected']['amount'], $lignes));
        $appele = array_sum(array_map(fn (array $l): int => $l['called']['amount'], $lignes));
        $net = $this->sum(array_column($lignes, 'fees_net'));
        $taxe = $this->sum(array_column($lignes, 'fees_tax'));
        $restes = $this->sum(array_column($lignes, 'fees_on_uncollected'));
        $travaux = 0;

        foreach ($this->grandLivre->movements([AccountRole::OwnerPayable], $devise, $debut, $fin, [$mandantId], null, [SourceType::SupplierAllocation]) as $m) {
            $travaux += (int) $m->debit->getAmount() - (int) $m->credit->getAmount();
        }

        $montant = fn (?int $v): ?array => $v === null ? null : Amount::minor($v, $devise);
        $compte = $this->parties->payoutAccounts([$mandantId], $today)[$mandantId] ?? null;
        $historique = $this->reversements->history($mandantId, self::PREVIOUS);
        $rapport = ManagementReport::query()->where('mandant_party_id', $mandantId)
            ->whereIn('status', [ReportStatus::Generated->value, ReportStatus::Published->value])
            ->where('period_start', '<=', $fin->toDateString())->where('period_end', '>', $debut->toDateString())
            ->orderByDesc('id')->first();

        return [
            'month' => $month->format('Y-m'),
            'currency' => $devise->getCode(),
            'available' => $this->honoraires->isActive(),
            'mandant' => AgencyShape::mandant($mandant->party),
            'mandates' => $mandant->mandates,
            'unit_count' => count($mandant->unitIds),
            'scheduled_on' => $mandant->scheduledOn,
            'tax_rate_pcm' => $this->honoraires->vatRatePcm($today),
            'units' => $lignes,
            'totals' => [
                'called' => Amount::minor($appele, $devise),
                'collected' => Amount::minor($encaisse, $devise),
                'fees' => $montant($net === null || $taxe === null ? null : $net + $taxe),
                'net' => $montant($net === null || $taxe === null ? null : $encaisse - $net - $taxe),
                'fees_on_uncollected' => $montant($restes),
            ],
            'calculation' => [
                'collected' => Amount::minor($encaisse, $devise),
                'fees_net' => $montant($net),
                'fees_tax' => $montant($taxe),
                'works' => Amount::minor($travaux, $devise),
                'net' => $montant($net === null || $taxe === null ? null : $encaisse - $net - $taxe - $travaux),
            ],
            'beneficiary' => ['name' => $mandant->party->displayName, 'bank_last4' => $compte?->last4],
            'previous' => [
                'total' => $historique->total,
                'items' => array_map(fn (MandantPayoutData $p): array => [
                    'id' => $p->id,
                    'batch_id' => $p->batchId,
                    'batch_number' => $p->batchNumber,
                    'status' => $p->status,
                    'executed_on' => $p->executedOn,
                    'net' => Amount::of($p->net),
                    'fees_settled' => Amount::of($p->feesSettled),
                    'bank_last4' => $p->bankLast4,
                ], $historique->items),
            ],
            'report' => $rapport === null ? null : ['id' => $rapport->id, 'status' => $rapport->status->value, 'number' => $rapport->number],
        ];
    }

    /**
     * @param  array<array-key, list<UnitFeeData>>  $parLot
     * @param  list<string>  $unitIds
     * @return list<array<string, mixed>>
     */
    private function lines(array $parLot, array $unitIds, CarbonImmutable $jour, Currency $devise): array
    {
        $ids = array_values(array_unique([...$unitIds, ...array_filter(array_map(strval(...), array_keys($parLot)), fn (string $id): bool => $id !== '')]));

        $fiches = $ids === [] ? [] : $this->lots->findMany($ids);
        $baux = [];

        foreach ($ids === [] ? [] : $this->baux->occupancyAt($ids, $jour) as $o) {
            if (! isset($baux[$o->unitId]) || $o->isMain) {
                $baux[$o->unitId] = $o->leaseId;
            }
        }

        $occupants = $baux === [] ? [] : $this->participants->tenantsAtMany(array_values(array_unique($baux)), $jour);
        $personnes = [];

        foreach ($occupants as $parBail) {
            foreach ($parBail as $p) {
                $personnes[$p->partyId] = $p->partyId;
            }
        }

        $noms = $personnes === [] ? [] : $this->parties->findMany(array_values($personnes));
        $montant = fn (?int $v): ?array => $v === null ? null : Amount::minor($v, $devise);
        $lignes = [];

        foreach (isset($parLot['']) ? [...$ids, ''] : $ids as $id) {
            $parts = $parLot[$id] ?? [];
            $encaisse = array_sum(array_map(fn (UnitFeeData $u): int => $u->collected, $parts));
            $net = $this->sum(array_map(fn (UnitFeeData $u): ?int => $u->net, $parts));
            $taxe = $this->sum(array_map(fn (UnitFeeData $u): ?int => $u->tax, $parts));
            $dates = array_filter(array_map(fn (UnitFeeData $u): ?string => $u->collectedOn, $parts));
            $fiche = $fiches[$id] ?? null;

            $lignes[] = [
                'unit' => $fiche === null ? null : [
                    'id' => $id,
                    'reference' => $fiche->reference,
                    'property_name' => $fiche->propertyName,
                    'unit_type' => ['key' => $fiche->unitTypeKey, 'semantic_key' => $fiche->unitTypeSemantic?->value],
                    'surface_hundredths' => $fiche->surfaceHundredths,
                ],
                'tenants' => isset($baux[$id]) ? array_map(fn ($p): array => ['id' => $p->partyId, 'display_name' => $noms[$p->partyId]->displayName], $occupants[$baux[$id]] ?? []) : [],
                'collected_on' => $dates === [] ? null : max($dates),
                'called' => Amount::minor(array_sum(array_map(fn (UnitFeeData $u): int => $u->called, $parts)), $devise),
                'collected' => Amount::minor($encaisse, $devise),
                'fees_net' => $montant($net),
                'fees_tax' => $montant($taxe),
                'fees' => $montant($net === null || $taxe === null ? null : $net + $taxe),
                'net' => $montant($net === null || $taxe === null ? null : $encaisse - $net - $taxe),
                'fees_on_uncollected' => $montant($this->sum(array_map(fn (UnitFeeData $u): ?int => $u->uncollectedFees, $parts))),
            ];
        }

        usort($lignes, fn (array $a, array $b): int => strnatcasecmp($a['unit']['reference'] ?? '', $b['unit']['reference'] ?? ''));

        return $lignes;
    }

    /**
     * Somme de montants unitaires ou de formes `{amount}` ; nulle dès qu'un terme est inconnu.
     *
     * @param  array<int, int|array{amount: int, currency: string}|null>  $valeurs
     */
    private function sum(array $valeurs): ?int
    {
        $total = 0;

        foreach ($valeurs as $v) {
            if ($v === null) {
                return null;
            }

            $total += is_array($v) ? $v['amount'] : $v;
        }

        return $total;
    }
}
