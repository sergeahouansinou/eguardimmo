<?php

declare(strict_types=1);

namespace App\Modules\Rent\Queries;

use App\Modules\Leases\Enums\LettingKind;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Modules\Rent\Enums\InstallmentStatus;
use App\Modules\Rent\Enums\ReceiptState;
use App\Modules\Rent\Models\Installment;
use App\Modules\Rent\Support\BillingCalendar;
use App\Shared\Http\ListWindow;
use Carbon\CarbonImmutable;

/**
 * Loyers d'un mois : KPI, compteurs d'onglets et lignes filtrées. Restes dus lus au grand livre, en requêtes bornées.
 */
final readonly class RentOverview
{
    public function __construct(
        private InstallmentViews $vues,
        private UnitDirectory $lots,
        private PartyDirectory $parties,
        private MandateDirectory $mandats,
        private OrganizationDirectory $organisation,
    ) {}

    /**
     * @param  array{tab: string, q: string|null, in: string, status: string|null, letting_kind: string|null, mandant: string|null, property: string|null, sort: string, direction: string|null, page: int, per_page: int}  $f
     * @return array{data: list<array<string, mixed>>, meta: array<string, mixed>}
     */
    public function of(CarbonImmutable $mois, array $f, CarbonImmutable $today): array
    {
        $devise = $this->organisation->currency()->getCode();
        $lignes = $this->rows($mois, $today, $devise);
        $appelees = array_values(array_filter($lignes, fn (array $l): bool => $l['status'] !== InstallmentStatus::Upcoming->value));
        $dues = array_values(array_filter($appelees, fn (array $l): bool => $l['outstanding'] > 0));
        $appele = array_sum(array_column($appelees, 'total'));
        $encaisse = array_sum(array_column($appelees, 'collected'));
        $onglets = [
            'all' => $lignes,
            'unpaid' => $dues,
            'receipts_pending' => array_values(array_filter($lignes, fn (array $l): bool => in_array($l['receipt_state'], [ReceiptState::Pending->value, ReceiptState::OnDemand->value], true))),
        ];
        $retenues = array_values(array_filter($onglets[$f['tab']], fn (array $l): bool => $this->keeps($l, $f)));
        $cle = fn (array $l): int|string|null => match ($f['sort']) {
            'tenant' => $l['tenant'],
            'total' => $l['total'],
            'outstanding' => $l['outstanding'],
            default => $l['due_date'],
        };
        $descendant = $f['direction'] === 'desc';
        usort($retenues, fn (array $a, array $b): int => ListWindow::compare($cle($a), $cle($b), $descendant) ?: strcmp($a['id'], $b['id']));
        $fenetre = ListWindow::page($retenues, $f['page'], $f['per_page'], $today->toDateString());
        $m = fn (int $montant): array => ['amount' => $montant, 'currency' => $devise];
        $mandants = [];
        $biens = [];

        foreach ($lignes as $l) {
            if ($l['mandant_party_id'] !== null) {
                $mandants[$l['mandant_party_id']] = (string) $l['mandant_name'];
            }

            if ($l['unit'] !== null) {
                $biens[$l['unit']['property_id']] = $l['unit']['property_name'];
            }
        }

        return [
            'data' => array_map(fn (array $l): array => $this->render($l, $m), $fenetre['rows']),
            'meta' => [
                ...$fenetre['meta'],
                'month' => $mois->format('Y-m'),
                'tabs' => array_map(count(...), $onglets),
                'kpis' => [
                    'called' => ['amount' => $m((int) $appele), 'count' => count($appelees)],
                    'collected' => ['amount' => $m((int) $encaisse), 'rate_percent' => $appele > 0 ? intdiv((int) $encaisse * 100 + intdiv((int) $appele, 2), (int) $appele) : null],
                    'outstanding' => ['amount' => $m((int) array_sum(array_column($dues, 'outstanding'))), 'count' => count($dues)],
                    'receipts' => ['issued' => count(array_filter($lignes, fn (array $l): bool => $l['receipt'] !== null)), 'awaiting_payment' => count($dues)],
                ],
                'totals' => [
                    'called' => $m((int) array_sum(array_map(fn (array $l): int => $l['status'] === InstallmentStatus::Upcoming->value ? 0 : $l['total'], $retenues))),
                    'collected' => $m((int) array_sum(array_column($retenues, 'collected'))),
                    'outstanding' => $m((int) array_sum(array_column($retenues, 'outstanding'))),
                ],
                'choices' => ['mandants' => ListWindow::options($mandants), 'properties' => ListWindow::options($biens), 'letting_kinds' => array_column(LettingKind::cases(), 'value')],
                'due_to_call' => Installment::query()->where('status', InstallmentStatus::Upcoming->value)->where('due_date', '<=', $today->addDays(BillingCalendar::NOTICE_LEAD_DAYS)->toDateString())->count(),
            ],
        ];
    }

    /**
     * @return list<array{id: string, lease_id: string, lease_reference: string|null, unit: array{id: string, reference: string, property_id: string, property_name: string, address: array<string, mixed>}|null, tenant_id: string|null, tenant: string|null, mandant_party_id: string|null, mandant_name: string|null, letting_kind: string|null, period_start: string, period_end: string, due_date: string, status: string, is_overdue: bool, total: int, collected: int, outstanding: int, notice: array{number: string, issued_on: string}|null, receipt: array{id: string, number: string, issued_on: string}|null, receipt_state: string}>
     */
    private function rows(CarbonImmutable $mois, CarbonImmutable $today, string $devise): array
    {
        $echeances = array_values(Installment::query()->with(['notice', 'receipt'])
            ->where('currency', $devise)
            ->where('status', '!=', InstallmentStatus::Cancelled->value)
            ->where('period_start', '>=', $mois->toDateString())
            ->where('period_start', '<', $mois->addMonth()->toDateString())
            ->orderBy('due_date')->orderBy('id')
            ->get()->all());

        if ($echeances === []) {
            return [];
        }

        $vue = $this->vues->of($echeances, $today);
        $lotIds = array_values(array_unique(array_filter(array_map(fn (Installment $e): ?string => $e->unit_id, $echeances))));
        $lots = $this->lots->findMany($lotIds);
        $couvertures = $this->mandats->coveringUnits($lotIds, $mois);
        $mandantDe = [];

        foreach ($echeances as $e) {
            $couverture = null;

            foreach ($couvertures as $candidate) {
                $candidate->unitId === $e->unit_id && $couverture = $candidate;
            }

            $mandantDe[$e->id] = $e->mandant_party_id ?? $couverture?->mandantPartyId;
        }

        $personnes = $this->parties->findMany(array_values(array_unique(array_filter([...array_map(fn (Installment $e): ?string => $e->party_id, $echeances), ...array_values($mandantDe)]))));
        $lignes = [];

        foreach ($echeances as $e) {
            $appelee = $e->status !== InstallmentStatus::Upcoming;
            $total = (int) $e->total_amount->getAmount();
            $reste = isset($vue->outstanding[$e->id]) ? max(0, (int) $vue->outstanding[$e->id]->getAmount()) : 0;
            $lot = $e->unit_id === null ? null : ($lots[$e->unit_id] ?? null);
            $bail = $vue->leases[$e->lease_id] ?? null;
            $mandant = $mandantDe[$e->id];
            $lignes[] = [
                'id' => $e->id,
                'lease_id' => $e->lease_id,
                'lease_reference' => $bail?->reference,
                'unit' => $lot === null ? null : ['id' => $lot->id, 'reference' => $lot->reference, 'property_id' => $lot->propertyId, 'property_name' => $lot->propertyName, 'address' => $lot->address],
                'tenant_id' => $e->party_id,
                'tenant' => $e->party_id === null ? null : ($personnes[$e->party_id] ?? null)?->displayName,
                'mandant_party_id' => $mandant,
                'mandant_name' => $mandant === null ? null : ($personnes[$mandant] ?? null)?->displayName,
                'letting_kind' => $bail === null ? null : LettingKind::fromRegime($bail->regimeKey)?->value,
                'period_start' => $e->period_start->toDateString(),
                'period_end' => $e->period_end->toDateString(),
                'due_date' => $e->due_date->toDateString(),
                'status' => $e->status->value,
                'is_overdue' => $e->status->isOpen() && $e->due_date->toDateString() < $today->toDateString(),
                'total' => $total,
                'collected' => $appelee ? $total - $reste : 0,
                'outstanding' => $reste,
                'notice' => $e->notice === null ? null : ['number' => $e->notice->number, 'issued_on' => $e->notice->issued_on->toDateString()],
                'receipt' => $e->receipt === null ? null : ['id' => $e->receipt->id, 'number' => $e->receipt->number, 'issued_on' => $e->receipt->issued_on->toDateString()],
                'receipt_state' => ($vue->receiptStates[$e->id] ?? ReceiptState::NotDue)->value,
            ];
        }

        return $lignes;
    }

    /**
     * @param  array<string, mixed>  $l
     * @param  array<string, mixed>  $f
     */
    private function keeps(array $l, array $f): bool
    {
        $lot = $l['unit'] === null ? [] : [$l['unit']['reference'], $l['unit']['property_name'], ...array_values(array_filter($l['unit']['address'], is_string(...)))];
        $textes = match ($f['in']) {
            'tenant' => [$l['tenant']],
            'property' => $lot,
            'lease' => [$l['lease_reference']],
            default => [$l['tenant'], $l['lease_reference'], ...$lot],
        };

        return ListWindow::found($textes, $f['q'])
            && ($f['status'] === null || ($f['status'] === 'overdue' ? $l['is_overdue'] : $l['status'] === $f['status']))
            && ($f['letting_kind'] === null || $l['letting_kind'] === $f['letting_kind'])
            && ($f['mandant'] === null || $l['mandant_party_id'] === $f['mandant'])
            && ($f['property'] === null || ($l['unit']['property_id'] ?? null) === $f['property']);
    }

    /**
     * @param  array<string, mixed>  $l
     * @param  callable(int): array{amount: int, currency: string}  $m
     * @return array<string, mixed>
     */
    private function render(array $l, callable $m): array
    {
        return [
            'id' => $l['id'],
            'lease' => ['id' => $l['lease_id'], 'reference' => $l['lease_reference']],
            'unit' => $l['unit'],
            'tenant' => $l['tenant_id'] === null ? null : ['id' => $l['tenant_id'], 'name' => $l['tenant']],
            'mandant' => $l['mandant_party_id'] === null ? null : ['id' => $l['mandant_party_id'], 'name' => $l['mandant_name']],
            'letting_kind' => $l['letting_kind'],
            'period' => ['start' => $l['period_start'], 'end' => $l['period_end']],
            'due_date' => $l['due_date'],
            'status' => $l['status'],
            'is_overdue' => $l['is_overdue'],
            'amounts' => ['total' => $m($l['total']), 'collected' => $m($l['collected']), 'outstanding' => $m($l['outstanding'])],
            'notice' => $l['notice'],
            'receipt' => $l['receipt'],
            'receipt_state' => $l['receipt_state'],
        ];
    }
}
