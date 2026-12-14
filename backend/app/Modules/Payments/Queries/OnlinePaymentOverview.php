<?php

declare(strict_types=1);

namespace App\Modules\Payments\Queries;

use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Payments\Enums\OnlinePaymentStatus;
use App\Modules\Payments\Models\OnlinePayment;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Shared\Http\ListWindow;
use Carbon\CarbonImmutable;
use Money\Money;

/**
 * Paiements en ligne vus par l'équipe : KPI, onglets et filtres. Les frais ne sont que ceux relevés chez le PSP.
 */
final readonly class OnlinePaymentOverview
{
    public function __construct(
        private LeaseDirectory $baux,
        private UnitDirectory $lots,
        private PartyDirectory $parties,
        private OrganizationDirectory $organisation,
    ) {}

    /**
     * @param  array{tab: string, q: string|null, in: string, from: string|null, to: string|null, method: string|null, state: string|null, property: string|null, sort: string, direction: string|null, page: int, per_page: int}  $f
     * @return array{data: list<array<string, mixed>>, meta: array<string, mixed>}
     */
    public function of(array $f, CarbonImmutable $today): array
    {
        $devise = $this->organisation->currency()->getCode();
        $lignes = $this->rows($devise);
        $m = fn (int $montant): array => ['amount' => $montant, 'currency' => $devise];
        $onglets = ['all' => $lignes];

        foreach (['paid', 'processing', 'failed'] as $etat) {
            $onglets[$etat] = array_values(array_filter($lignes, fn (array $l): bool => $l['state'] === $etat));
        }

        $retenues = array_values(array_filter($onglets[$f['tab']], fn (array $l): bool => $this->keeps($l, $f)));
        $cle = match ($f['sort']) {
            'amount' => 'amount',
            'tenant' => 'tenant_name',
            default => 'created_at',
        };
        $descendant = $f['direction'] === null ? $cle !== 'tenant_name' : $f['direction'] === 'desc';
        usort($retenues, fn (array $a, array $b): int => ListWindow::compare($a[$cle], $b[$cle], $descendant) ?: strcmp($b['id'], $a['id']));
        $fenetre = ListWindow::page($retenues, $f['page'], $f['per_page'], $today->toDateString());
        $mois = $today->format('Y-m');
        $payes = array_values(array_filter($onglets['paid'], fn (array $l): bool => str_starts_with((string) $l['confirmed_at'], $mois)));
        $echecs = array_values(array_filter($onglets['failed'], fn (array $l): bool => str_starts_with($l['created_at'], $mois)));
        usort($echecs, fn (array $a, array $b): int => strcmp($b['created_at'], $a['created_at']));
        $biens = [];

        foreach ($lignes as $l) {
            if ($l['unit'] !== null) {
                $biens[$l['unit']['property_id']] = $l['unit']['property_name'];
            }
        }

        return [
            'data' => array_map(fn (array $l): array => $this->render($l, $m), $fenetre['rows']),
            'meta' => [
                ...$fenetre['meta'],
                'tabs' => array_map(count(...), $onglets),
                'kpis' => [
                    'paid' => ['month' => $mois, 'amount' => $m((int) array_sum(array_column($payes, 'amount'))), 'count' => count($payes)],
                    'processing' => ['amount' => $m((int) array_sum(array_column($onglets['processing'], 'amount'))), 'count' => count($onglets['processing'])],
                    'failed' => [
                        'month' => $mois,
                        'count' => count($echecs),
                        'latest' => $echecs === [] ? null : ['id' => $echecs[0]['id'], 'tenant' => $echecs[0]['tenant_name'], 'method' => $echecs[0]['method'], 'failure_code' => $echecs[0]['failure_code']],
                    ],
                    'fees' => [
                        'month' => $mois,
                        'amount' => $m((int) array_sum(array_column($payes, 'fees'))),
                        'pending_count' => count(array_filter($payes, fn (array $l): bool => $l['fees'] === null)),
                    ],
                ],
                'choices' => ['properties' => ListWindow::options($biens)],
            ],
        ];
    }

    /**
     * @return list<array{id: string, created_at: string, confirmed_at: string|null, lease_id: string, lease_reference: string|null, tenant_id: string, tenant_name: string|null, unit: array{id: string, reference: string, property_id: string, property_name: string}|null, method: string, amount: int, fees: int|null, provider_fee: int|null, application_fee: int|null, net: int|null, status: string, state: string, failure_code: string|null}>
     */
    private function rows(string $devise): array
    {
        $paiements = array_values(OnlinePayment::query()->where('currency', $devise)->get()->all());

        if ($paiements === []) {
            return [];
        }

        $baux = [];

        foreach ($this->baux->findMany(array_values(array_unique(array_map(fn (OnlinePayment $p): string => $p->lease_id, $paiements)))) as $bail) {
            $baux[$bail->id] = $bail;
        }

        $lots = $this->lots->findMany(array_values(array_unique(array_filter(array_map(fn ($b): ?string => $b->units[0]->unitId ?? null, array_values($baux))))));
        $personnes = $this->parties->findMany(array_values(array_unique(array_map(fn (OnlinePayment $p): string => $p->party_id, $paiements))));
        $montant = fn (?Money $valeur): ?int => $valeur === null ? null : (int) $valeur->getAmount();
        $lignes = [];

        foreach ($paiements as $p) {
            $lotId = isset($baux[$p->lease_id]) ? ($baux[$p->lease_id]->units[0]->unitId ?? null) : null;
            $lot = $lotId === null ? null : ($lots[$lotId] ?? null);
            $releves = $p->fees_recorded_at !== null;
            $lignes[] = [
                'id' => $p->id,
                'created_at' => $p->created_at->toIso8601String(),
                'confirmed_at' => $p->confirmed_at?->toIso8601String(),
                'lease_id' => $p->lease_id,
                'lease_reference' => ($baux[$p->lease_id] ?? null)?->reference,
                'tenant_id' => $p->party_id,
                'tenant_name' => ($personnes[$p->party_id] ?? null)?->displayName,
                'unit' => $lot === null ? null : ['id' => $lot->id, 'reference' => $lot->reference, 'property_id' => $lot->propertyId, 'property_name' => $lot->propertyName],
                'method' => $p->method->value,
                'amount' => (int) $p->amount->getAmount(),
                'fees' => $releves ? (int) $montant($p->provider_fee) + (int) $montant($p->application_fee) : null,
                'provider_fee' => $releves ? $montant($p->provider_fee) : null,
                'application_fee' => $releves ? $montant($p->application_fee) : null,
                'net' => $releves ? $montant($p->net_amount) : null,
                'status' => $p->status->value,
                'state' => match ($p->status) {
                    OnlinePaymentStatus::Succeeded => 'paid',
                    OnlinePaymentStatus::Failed => 'failed',
                    OnlinePaymentStatus::Pending, OnlinePaymentStatus::Processing => 'processing',
                    OnlinePaymentStatus::Cancelled, OnlinePaymentStatus::Expired => 'cancelled',
                },
                'failure_code' => $p->failure_code,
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
        $lot = $l['unit'] === null ? [] : [$l['unit']['reference'], $l['unit']['property_name']];
        $textes = match ($f['in']) {
            'tenant' => [$l['tenant_name']],
            'property' => $lot,
            'reference' => [$l['lease_reference']],
            default => [$l['tenant_name'], $l['lease_reference'], ...$lot],
        };
        $jour = substr($l['created_at'], 0, 10);

        return ListWindow::found($textes, $f['q'])
            && ($f['from'] === null || $jour >= $f['from'])
            && ($f['to'] === null || $jour <= $f['to'])
            && ($f['method'] === null || $l['method'] === $f['method'])
            && ($f['state'] === null || $l['state'] === $f['state'])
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
            'created_at' => $l['created_at'],
            'confirmed_at' => $l['confirmed_at'],
            'lease' => ['id' => $l['lease_id'], 'reference' => $l['lease_reference']],
            'tenant' => ['id' => $l['tenant_id'], 'name' => $l['tenant_name']],
            'unit' => $l['unit'],
            'method' => $l['method'],
            'amount' => $m($l['amount']),
            'fees' => $l['fees'] === null ? null : ['total' => $m($l['fees']), 'provider' => $m((int) $l['provider_fee']), 'application' => $m((int) $l['application_fee'])],
            'net' => $l['net'] === null ? null : $m($l['net']),
            'status' => $l['status'],
            'state' => $l['state'],
            'failure_code' => $l['failure_code'],
        ];
    }
}
