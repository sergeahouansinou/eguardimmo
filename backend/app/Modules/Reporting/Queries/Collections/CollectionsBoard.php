<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Collections;

use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\OwnerFunds\Data\MandateFeePeriodData;
use App\Modules\OwnerFunds\PublicApi\CollectionReconciliation;
use App\Modules\OwnerFunds\PublicApi\OwnerFeeDirectory;
use App\Modules\OwnerFunds\PublicApi\PaymentFeeEstimator;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Modules\Rent\Data\ReceivedPaymentData;
use App\Modules\Rent\Enums\PaymentStatus;
use App\Modules\Rent\PublicApi\PaymentDirectory;
use App\Modules\Reporting\Support\Amount;
use App\Shared\Http\ListWindow;
use Carbon\CarbonImmutable;
use Money\Currency;

/**
 * Encaissements d'une période : KPI, onglets, rapprochement bancaire et honoraires estimés.
 */
final readonly class CollectionsBoard
{
    public function __construct(
        private PaymentDirectory $encaissements,
        private LeaseDirectory $baux,
        private UnitDirectory $lots,
        private PartyDirectory $parties,
        private CollectionReconciliation $pointage,
        private OwnerFeeDirectory $honoraires,
        private PaymentFeeEstimator $estimation,
        private OrganizationDirectory $organisation,
    ) {}

    /**
     * @param  array{from: CarbonImmutable, to: CarbonImmutable, compare_from: CarbonImmutable|null, compare_to: CarbonImmutable|null, tab: string, q: string|null, in: string, method: list<string>, mandant: string|null, property: string|null, amount_min: int|null, amount_max: int|null, sort: string, direction: string|null, page: int, per_page: int}  $f
     * @return array{data: list<array<string, mixed>>, meta: array<string, mixed>}
     */
    public function of(array $f, CarbonImmutable $today): array
    {
        $devise = $this->organisation->currency();
        $m = fn (int $montant): array => Amount::minor($montant, $devise);
        $lignes = $this->rows($f['from'], $f['to'], $devise);
        $recues = array_values(array_filter($lignes, fn (array $l): bool => $l['state'] !== 'rejected'));
        $onglets = [
            'received' => $recues,
            'to_reconcile' => array_values(array_filter($recues, fn (array $l): bool => $l['state'] === 'unmatched')),
            'rejected' => array_values(array_filter($lignes, fn (array $l): bool => $l['state'] === 'rejected')),
        ];
        $retenues = array_values(array_filter($onglets[$f['tab']], fn (array $l): bool => $this->keeps($l, $f)));
        $cle = fn (array $l): int|string|null => match ($f['sort']) {
            'amount' => $l['amount'],
            'tenant' => $l['tenant'],
            'mandant' => $l['mandant'],
            default => $l['received_on'],
        };
        $descendant = $f['direction'] === null ? in_array($f['sort'], ['date', 'amount'], true) : $f['direction'] === 'desc';
        usort($retenues, fn (array $a, array $b): int => ListWindow::compare($cle($a), $cle($b), $descendant) ?: strcmp($b['id'], $a['id']));
        $fenetre = ListWindow::page($retenues, $f['page'], $f['per_page'], $today->toDateString());
        $mois = $this->encaissements->calledForMonth($f['from'], $devise);
        $appele = (int) $mois->called->getAmount();
        $reste = (int) $mois->outstanding->getAmount();
        $premier = $onglets['to_reconcile'][0] ?? null;
        $choix = ['mandants' => [], 'properties' => []];

        foreach ($lignes as $l) {
            if ($l['mandant_id'] !== null) {
                $choix['mandants'][$l['mandant_id']] = (string) $l['mandant'];
            }

            if ($l['unit'] !== null) {
                $choix['properties'][$l['unit']['property_id']] = $l['unit']['property_name'];
            }
        }

        $sansHonoraires = array_filter($retenues, fn (array $l): bool => $l['mandant_id'] !== null && $l['state'] !== 'rejected' && $l['fees'] === null);

        return [
            'data' => array_map(fn (array $l): array => [
                'id' => $l['id'],
                'received_on' => $l['received_on'],
                'tenant' => $l['tenant_id'] === null ? null : ['id' => $l['tenant_id'], 'name' => $l['tenant']],
                'lease' => ['id' => $l['lease_id'], 'reference' => $l['lease_reference']],
                'unit' => $l['unit'],
                'mandant' => $l['mandant_id'] === null ? null : ['id' => $l['mandant_id'], 'name' => $l['mandant']],
                'method' => $l['method'],
                'online' => $l['online'],
                'reference' => $l['reference'],
                'amount' => $m($l['amount']),
                'fees' => $l['fees'] === null ? null : ['amount' => $m($l['fees']), 'estimated' => true],
                'state' => $l['state'],
                'cancelled_on' => $l['cancelled_on'],
                'cancellation_reason' => $l['cancellation_reason'],
                'allocations' => $l['allocations'],
                'advance' => $m($l['advance']),
            ], $fenetre['rows']),
            'meta' => [
                ...$fenetre['meta'],
                'period' => ['from' => $f['from']->toDateString(), 'to' => $f['to']->toDateString()],
                'tabs' => array_map(count(...), $onglets),
                'kpis' => [
                    'collected' => ['amount' => $m((int) array_sum(array_column($recues, 'amount'))), 'count' => count($recues)],
                    'called' => [
                        'month' => $f['from']->format('Y-m'),
                        'amount' => $m($appele),
                        'collected' => $m($appele - $reste),
                        'rate_percent' => $appele > 0 ? intdiv(($appele - $reste) * 100 + intdiv($appele, 2), $appele) : null,
                    ],
                    'remaining' => ['month' => $f['from']->format('Y-m'), 'amount' => $m($reste), 'tenants' => $mois->debtors],
                    'fees' => $this->fees($f['from'], $f['to'], $today, $devise),
                    'to_reconcile' => [
                        'count' => count($onglets['to_reconcile']),
                        'first' => $premier === null ? null : ['id' => $premier['id'], 'tenant' => $premier['tenant'], 'method' => $premier['method']],
                    ],
                ],
                'totals' => [
                    'amount' => $m((int) array_sum(array_column($retenues, 'amount'))),
                    'fees' => $sansHonoraires === [] ? $m((int) array_sum(array_column($retenues, 'fees'))) : null,
                ],
                'comparison' => $this->comparison($f['compare_from'], $f['compare_to'], $devise),
                'choices' => [...array_map(ListWindow::options(...), $choix), 'methods' => ['transfer', 'cheque', 'cash', 'direct_debit', 'card']],
            ],
        ];
    }

    /**
     * @return list<array{id: string, received_on: string, tenant_id: string|null, tenant: string|null, lease_id: string, lease_reference: string|null, unit: array{id: string, reference: string, property_id: string, property_name: string}|null, mandant_id: string|null, mandant: string|null, method: string, online: bool, reference: string|null, amount: int, fees: int|null, state: string, cancelled_on: string|null, cancellation_reason: string|null, allocations: list<array{installment_id: string, period: array{start: string, end: string}, amount: array{amount: int, currency: string}}>, advance: int}>
     */
    private function rows(CarbonImmutable $from, CarbonImmutable $to, Currency $devise): array
    {
        $paiements = $this->encaissements->receivedBetween($from, $to, $devise);

        if ($paiements === []) {
            return [];
        }

        $baux = [];

        foreach ($this->baux->findMany(array_values(array_unique(array_map(fn (ReceivedPaymentData $p): string => $p->leaseId, $paiements)))) as $bail) {
            $baux[$bail->id] = $bail;
        }

        $lotDe = [];
        $mandantDe = [];

        foreach ($paiements as $p) {
            $premiere = $p->allocations[0] ?? null;
            $lotDe[$p->id] = $premiere->unitId ?? (($baux[$p->leaseId] ?? null)?->units[0] ?? null)?->unitId;
            $mandantDe[$p->id] = $premiere?->mandantPartyId;
        }

        $lots = $this->lots->findMany(array_values(array_unique(array_filter($lotDe))));
        $personnes = $this->parties->findMany(array_values(array_unique(array_filter([...array_map(fn (ReceivedPaymentData $p): ?string => $p->partyId, $paiements), ...array_values($mandantDe)]))));
        $pointees = $this->pointage->entryStates(array_values(array_filter(array_map(
            fn (ReceivedPaymentData $p): ?string => $p->status === PaymentStatus::Recorded ? $p->ledgerEntryId : null,
            $paiements,
        ))));
        $honoraires = $this->estimate($paiements, $to, $devise);
        $lignes = [];

        foreach ($paiements as $p) {
            $lot = $lotDe[$p->id] === null ? null : ($lots[$lotDe[$p->id]] ?? null);
            $mandant = $mandantDe[$p->id];
            $impute = 0;
            $imputations = [];

            foreach ($p->allocations as $a) {
                $impute += (int) $a->amount->getAmount();
                $imputations[] = ['installment_id' => $a->installmentId, 'period' => ['start' => $a->periodStart, 'end' => $a->periodEnd], 'amount' => Amount::of($a->amount)];
            }

            $lignes[] = [
                'id' => $p->id,
                'received_on' => $p->receivedOn,
                'tenant_id' => $p->partyId,
                'tenant' => $p->partyId === null ? null : ($personnes[$p->partyId] ?? null)?->displayName,
                'lease_id' => $p->leaseId,
                'lease_reference' => ($baux[$p->leaseId] ?? null)?->reference,
                'unit' => $lot === null ? null : ['id' => $lot->id, 'reference' => $lot->reference, 'property_id' => $lot->propertyId, 'property_name' => $lot->propertyName],
                'mandant_id' => $mandant,
                'mandant' => $mandant === null ? null : ($personnes[$mandant] ?? null)?->displayName,
                'method' => $p->method->value,
                'online' => $p->online,
                'reference' => $p->reference,
                'amount' => (int) $p->amount->getAmount(),
                'fees' => $honoraires[$p->id] ?? null,
                'state' => match (true) {
                    $p->status === PaymentStatus::Cancelled => 'rejected',
                    $p->ledgerEntryId === null || ! isset($pointees[$p->ledgerEntryId]) => 'not_applicable',
                    $pointees[$p->ledgerEntryId] => 'matched',
                    default => 'unmatched',
                },
                'cancelled_on' => $p->cancelledOn,
                'cancellation_reason' => $p->cancellationReason,
                'allocations' => $imputations,
                'advance' => $p->status === PaymentStatus::Recorded ? max(0, (int) $p->amount->getAmount() - $impute) : 0,
            ];
        }

        return $lignes;
    }

    /**
     * @param  list<ReceivedPaymentData>  $paiements
     * @return array<string, int|null> par encaissement sous mandat
     */
    private function estimate(array $paiements, CarbonImmutable $to, Currency $devise): array
    {
        if (! $this->honoraires->isActive()) {
            return [];
        }

        $parts = [];

        foreach ($paiements as $p) {
            if ($p->status !== PaymentStatus::Recorded) {
                continue;
            }

            foreach ($p->allocations as $i => $a) {
                if ($a->mandateId !== null) {
                    $parts[$p->id.'|'.$i] = ['mandate_id' => $a->mandateId, 'date' => $p->receivedOn, 'rent' => (int) $a->rent->getAmount(), 'charges' => (int) $a->charges->getAmount()];
                }
            }
        }

        $totaux = [];

        foreach ($this->estimation->estimate($parts, $this->honoraires->vatRatePcm($to), $devise) as $cle => $montant) {
            $id = explode('|', $cle)[0];
            $courant = array_key_exists($id, $totaux) ? $totaux[$id] : 0;
            $totaux[$id] = $montant === null || $courant === null ? null : $courant + $montant;
        }

        return $totaux;
    }

    /**
     * Honoraires du mandat sur la période : relevés posés, sinon estimation au barème (OwnerFunds).
     *
     * @return array{amount: array{amount: int, currency: string}|null, source: string|null}
     */
    private function fees(CarbonImmutable $from, CarbonImmutable $to, CarbonImmutable $today, Currency $devise): array
    {
        if (! $this->honoraires->isActive()) {
            return ['amount' => null, 'source' => null];
        }

        $mandats = $this->honoraires->between($from, $to, $today);
        $inconnu = array_filter($mandats, fn (MandateFeePeriodData $p): bool => $p->net === null || $p->tax === null);
        $sources = array_values(array_unique(array_map(fn (MandateFeePeriodData $p): string => $p->source, $mandats)));

        return [
            'amount' => $inconnu === [] ? Amount::minor((int) array_sum(array_map(fn (MandateFeePeriodData $p): int => (int) $p->net + (int) $p->tax, $mandats)), $devise) : null,
            'source' => match (count($sources)) {
                0 => null,
                1 => $sources[0],
                default => 'mixed',
            },
        ];
    }

    /**
     * @return array{from: string, to: string, amount: array{amount: int, currency: string}, count: int}|null
     */
    private function comparison(?CarbonImmutable $from, ?CarbonImmutable $to, Currency $devise): ?array
    {
        if ($from === null || $to === null) {
            return null;
        }

        $recus = array_filter($this->encaissements->receivedBetween($from, $to, $devise), fn (ReceivedPaymentData $p): bool => $p->status === PaymentStatus::Recorded);

        return [
            'from' => $from->toDateString(),
            'to' => $to->toDateString(),
            'amount' => Amount::minor((int) array_sum(array_map(fn (ReceivedPaymentData $p): int => (int) $p->amount->getAmount(), $recus)), $devise),
            'count' => count($recus),
        ];
    }

    /**
     * @param  array<string, mixed>  $l
     * @param  array<string, mixed>  $f
     */
    private function keeps(array $l, array $f): bool
    {
        $lot = $l['unit'] === null ? [] : [$l['unit']['reference'], $l['unit']['property_name']];
        $textes = match ($f['in']) {
            'tenant' => [$l['tenant']],
            'property' => $lot,
            'reference' => [$l['reference']],
            default => [$l['tenant'], $l['reference'], $l['lease_reference'], ...$lot],
        };

        return ListWindow::found($textes, $f['q'])
            && ($f['method'] === [] || in_array($l['method'], $f['method'], true))
            && ($f['mandant'] === null || $l['mandant_id'] === $f['mandant'])
            && ($f['property'] === null || ($l['unit']['property_id'] ?? null) === $f['property'])
            && ($f['amount_min'] === null || $l['amount'] >= $f['amount_min'])
            && ($f['amount_max'] === null || $l['amount'] <= $f['amount_max']);
    }
}
