<?php

declare(strict_types=1);

namespace App\Modules\Payments\Queries;

use App\Modules\Leases\Data\LeaseData;
use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Payments\Enums\OnlinePaymentStatus;
use App\Modules\Payments\Models\OnlinePayment;
use App\Modules\Properties\Data\UnitData;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Shared\Http\ListWindow;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;
use Money\Money;

/**
 * Paiements en ligne vus par l'équipe : KPI, onglets et filtres. Les frais ne sont que ceux relevés chez le PSP.
 * Compteurs, totaux, filtres et page sont calculés en SQL ; la recherche texte y devient une liste de baux et de locataires.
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
        $jour = $today->toDateString();
        $mois = $today->format('Y-m');
        $m = fn (int $montant): array => ['amount' => $montant, 'currency' => $devise];
        $k = $this->figures($devise, $today);
        $dossiers = $this->leases($devise);
        $noms = $this->tenantNames($devise);
        $requete = $this->filtered($f, $devise, $dossiers, $noms);
        $sommes = (clone $requete)->selectRaw('count(*) as nombre')->toBase()->first();
        $echec = $k['failed_month'] === 0 ? null : $this->latestFailure($devise, $today);
        $biens = [];

        foreach ($dossiers as $dossier) {
            if ($dossier['unit'] !== null) {
                $biens[$dossier['unit']->propertyId] = $dossier['unit']->propertyName;
            }
        }

        return [
            'data' => array_map(fn (array $l): array => $this->render($l, $m), $this->rows($this->pageIds($requete, $f, $noms), $dossiers, $noms)),
            'meta' => [
                ...ListWindow::meta((int) ($sommes->nombre ?? 0), $f['page'], $f['per_page'], $jour),
                'tabs' => $k['tabs'],
                'kpis' => [
                    'paid' => ['month' => $mois, 'amount' => $m($k['paid_amount']), 'count' => $k['paid_count']],
                    'processing' => ['amount' => $m($k['processing_amount']), 'count' => $k['tabs']['processing']],
                    'failed' => [
                        'month' => $mois,
                        'count' => $k['failed_month'],
                        'latest' => $echec === null ? null : ['id' => $echec->id, 'tenant' => $noms[$echec->party_id] ?? null, 'method' => $echec->method->value, 'failure_code' => $echec->failure_code],
                    ],
                    'fees' => [
                        'month' => $mois,
                        'amount' => $m($k['fees']),
                        'pending_count' => $k['fees_pending'],
                    ],
                ],
                'choices' => ['properties' => ListWindow::options($biens)],
            ],
        ];
    }

    /**
     * @return Builder<OnlinePayment>
     */
    private function base(string $devise): Builder
    {
        return OnlinePayment::query()->where('currency', $devise);
    }

    /**
     * @return 'paid'|'failed'|'processing'|'cancelled'
     */
    private function state(OnlinePaymentStatus $statut): string
    {
        return match ($statut) {
            OnlinePaymentStatus::Succeeded => 'paid',
            OnlinePaymentStatus::Failed => 'failed',
            OnlinePaymentStatus::Pending, OnlinePaymentStatus::Processing => 'processing',
            OnlinePaymentStatus::Cancelled, OnlinePaymentStatus::Expired => 'cancelled',
        };
    }

    /**
     * @return list<string>
     */
    private function statuses(string $etat): array
    {
        return array_values(array_map(
            fn (OnlinePaymentStatus $s): string => $s->value,
            array_filter(OnlinePaymentStatus::cases(), fn (OnlinePaymentStatus $s): bool => $this->state($s) === $etat),
        ));
    }

    /**
     * @return array{tabs: array{all: int, paid: int, processing: int, failed: int}, paid_amount: int, paid_count: int, processing_amount: int, failed_month: int, fees: int, fees_pending: int}
     */
    private function figures(string $devise, CarbonImmutable $today): array
    {
        $debut = $today->startOfMonth()->toDateString();
        $fin = $today->startOfMonth()->addMonth()->toDateString();
        $groupes = $this->base($devise)
            ->selectRaw(
                'status, count(*) as nombre, sum(amount) as montant, '
                .'sum(case when confirmed_at >= ? and confirmed_at < ? then 1 else 0 end) as confirmes, '
                .'sum(case when confirmed_at >= ? and confirmed_at < ? then amount else 0 end) as montant_confirme, '
                .'sum(case when confirmed_at >= ? and confirmed_at < ? and fees_recorded_at is not null then coalesce(provider_fee, 0) + coalesce(application_fee, 0) else 0 end) as frais, '
                .'sum(case when confirmed_at >= ? and confirmed_at < ? and fees_recorded_at is null then 1 else 0 end) as sans_frais, '
                .'sum(case when created_at >= ? and created_at < ? then 1 else 0 end) as crees',
                [$debut, $fin, $debut, $fin, $debut, $fin, $debut, $fin, $debut, $fin],
            )
            ->groupBy('status')
            ->toBase()->get();
        $k = ['tabs' => ['all' => 0, 'paid' => 0, 'processing' => 0, 'failed' => 0], 'paid_amount' => 0, 'paid_count' => 0, 'processing_amount' => 0, 'failed_month' => 0, 'fees' => 0, 'fees_pending' => 0];

        foreach ($groupes as $g) {
            $etat = $this->state(OnlinePaymentStatus::from((string) $g->status));
            $k['tabs']['all'] += (int) $g->nombre;

            if ($etat !== 'cancelled') {
                $k['tabs'][$etat] += (int) $g->nombre;
            }

            if ($etat === 'paid') {
                $k['paid_count'] += (int) $g->confirmes;
                $k['paid_amount'] += (int) $g->montant_confirme;
                $k['fees'] += (int) $g->frais;
                $k['fees_pending'] += (int) $g->sans_frais;
            }

            $k['processing_amount'] += $etat === 'processing' ? (int) $g->montant : 0;
            $k['failed_month'] += $etat === 'failed' ? (int) $g->crees : 0;
        }

        return $k;
    }

    private function latestFailure(string $devise, CarbonImmutable $today): ?OnlinePayment
    {
        return $this->base($devise)
            ->whereIn('status', $this->statuses('failed'))
            ->where('created_at', '>=', $today->startOfMonth()->toDateString())
            ->where('created_at', '<', $today->startOfMonth()->addMonth()->toDateString())
            ->orderByRaw('substr(created_at, 1, 19) desc')
            ->orderBy('id')
            ->first(['id', 'party_id', 'method', 'failure_code']);
    }

    /**
     * Baux qui ont au moins un paiement, avec leur lot principal, dans l'ordre du premier paiement.
     *
     * @return array<string, array{reference: string, unit: UnitData|null}>
     */
    private function leases(string $devise): array
    {
        $ids = array_values(array_map(strval(...), $this->base($devise)->groupBy('lease_id')->orderByRaw('min(id)')->toBase()->pluck('lease_id')->all()));

        if ($ids === []) {
            return [];
        }

        $baux = [];

        foreach ($this->baux->findMany($ids) as $bail) {
            $baux[$bail->id] = $bail;
        }

        $lots = $this->lots->findMany(array_values(array_unique(array_filter(array_map(fn (LeaseData $b): ?string => $b->units[0]->unitId ?? null, array_values($baux))))));
        $dossiers = [];

        foreach ($ids as $id) {
            $lotId = isset($baux[$id]) ? ($baux[$id]->units[0]->unitId ?? null) : null;
            $dossiers[$id] = ['reference' => $baux[$id]->reference, 'unit' => $lotId === null ? null : ($lots[$lotId] ?? null)];
        }

        return $dossiers;
    }

    /**
     * @return array<string, string> nom par identifiant de locataire payeur
     */
    private function tenantNames(string $devise): array
    {
        $ids = array_values(array_map(strval(...), $this->base($devise)->distinct()->toBase()->pluck('party_id')->all()));
        $personnes = $this->parties->findMany($ids);
        $noms = [];

        foreach ($ids as $id) {
            $noms[$id] = (string) ($personnes[$id] ?? null)?->displayName;
        }

        return $noms;
    }

    /**
     * @param  array{tab: string, q: string|null, in: string, from: string|null, to: string|null, method: string|null, state: string|null, property: string|null, sort: string, direction: string|null, page: int, per_page: int}  $f
     * @param  array<string, array{reference: string, unit: UnitData|null}>  $dossiers
     * @param  array<string, string>  $noms
     * @return Builder<OnlinePayment>
     */
    private function filtered(array $f, string $devise, array $dossiers, array $noms): Builder
    {
        $requete = $this->base($devise)
            ->when($f['tab'] !== 'all', fn (Builder $q) => $q->whereIn('status', $this->statuses($f['tab'])))
            ->when($f['state'] !== null, fn (Builder $q) => $q->whereIn('status', $this->statuses((string) $f['state'])))
            ->when($f['method'] !== null, fn (Builder $q) => $q->where('method', $f['method']))
            ->when($f['from'] !== null, fn (Builder $q) => $q->where('created_at', '>=', $f['from']))
            ->when($f['to'] !== null, fn (Builder $q) => $q->where('created_at', '<', ListWindow::dayAfter((string) $f['to'])))
            ->when($f['property'] !== null, fn (Builder $q) => $q->whereIn('lease_id', array_keys(array_filter($dossiers, fn (array $d): bool => $d['unit']?->propertyId === $f['property']))));

        if ($f['q'] === null) {
            return $requete;
        }

        $baux = array_keys(array_filter($dossiers, function (array $d) use ($f): bool {
            $lot = $d['unit'] === null ? [] : [$d['unit']->reference, $d['unit']->propertyName];

            return ListWindow::found(match ($f['in']) {
                'tenant' => [],
                'property' => $lot,
                'reference' => [$d['reference']],
                default => [$d['reference'], ...$lot],
            }, $f['q']);
        }));
        $locataires = in_array($f['in'], ['all', 'tenant'], true)
            ? array_keys(array_filter($noms, fn (string $nom): bool => ListWindow::found([$nom], $f['q'])))
            : [];

        return $requete->where(fn (Builder $q) => $q->whereIn('lease_id', $baux)->orWhereIn('party_id', $locataires));
    }

    /**
     * @param  Builder<OnlinePayment>  $requete
     * @param  array{tab: string, q: string|null, in: string, from: string|null, to: string|null, method: string|null, state: string|null, property: string|null, sort: string, direction: string|null, page: int, per_page: int}  $f
     * @param  array<string, string>  $noms
     * @return list<string>
     */
    private function pageIds(Builder $requete, array $f, array $noms): array
    {
        $descendant = $f['direction'] === null ? $f['sort'] !== 'tenant' : $f['direction'] === 'desc';
        $debut = ($f['page'] - 1) * $f['per_page'];

        if ($f['sort'] === 'tenant') {
            $retenues = [];

            foreach ($requete->toBase()->get(['id', 'party_id']) as $p) {
                $retenues[] = ['id' => (string) $p->id, 'nom' => $noms[(string) $p->party_id] ?? null];
            }

            usort($retenues, fn (array $a, array $b): int => ListWindow::compare($a['nom'], $b['nom'], $descendant) ?: strcmp($b['id'], $a['id']));

            return array_column(array_slice($retenues, $debut, $f['per_page']), 'id');
        }

        // Tri à la seconde, comme la date rendue : à égalité, l'identifiant départage.
        if ($f['sort'] === 'amount') {
            $requete->orderBy('amount', $descendant ? 'desc' : 'asc');
        } else {
            $requete->orderByRaw($descendant ? 'substr(created_at, 1, 19) desc' : 'substr(created_at, 1, 19) asc');
        }

        return array_values(array_map(strval(...), $requete->orderByDesc('id')->offset($debut)->limit($f['per_page'])->toBase()->pluck('id')->all()));
    }

    /**
     * @param  list<string>  $ids  page demandée, dans l'ordre d'affichage
     * @param  array<string, array{reference: string, unit: UnitData|null}>  $dossiers
     * @param  array<string, string>  $noms
     * @return list<array{id: string, created_at: string, confirmed_at: string|null, lease_id: string, lease_reference: string|null, tenant_id: string, tenant_name: string|null, unit: array{id: string, reference: string, property_id: string, property_name: string}|null, method: string, amount: int, fees: int|null, provider_fee: int|null, application_fee: int|null, net: int|null, status: string, state: string, failure_code: string|null}>
     */
    private function rows(array $ids, array $dossiers, array $noms): array
    {
        if ($ids === []) {
            return [];
        }

        $paiements = OnlinePayment::query()->whereIn('id', $ids)->get()->keyBy('id');
        $montant = fn (?Money $valeur): ?int => $valeur === null ? null : (int) $valeur->getAmount();
        $lignes = [];

        foreach ($ids as $id) {
            $p = $paiements->get($id);

            if ($p === null) {
                continue;
            }

            $lot = ($dossiers[$p->lease_id] ?? null)['unit'] ?? null;
            $releves = $p->fees_recorded_at !== null;
            $lignes[] = [
                'id' => $p->id,
                'created_at' => $p->created_at->toIso8601String(),
                'confirmed_at' => $p->confirmed_at?->toIso8601String(),
                'lease_id' => $p->lease_id,
                'lease_reference' => ($dossiers[$p->lease_id] ?? null)['reference'] ?? null,
                'tenant_id' => $p->party_id,
                'tenant_name' => $noms[$p->party_id] ?? null,
                'unit' => $lot === null ? null : ['id' => $lot->id, 'reference' => $lot->reference, 'property_id' => $lot->propertyId, 'property_name' => $lot->propertyName],
                'method' => $p->method->value,
                'amount' => (int) $p->amount->getAmount(),
                'fees' => $releves ? (int) $montant($p->provider_fee) + (int) $montant($p->application_fee) : null,
                'provider_fee' => $releves ? $montant($p->provider_fee) : null,
                'application_fee' => $releves ? $montant($p->application_fee) : null,
                'net' => $releves ? $montant($p->net_amount) : null,
                'status' => $p->status->value,
                'state' => $this->state($p->status),
                'failure_code' => $p->failure_code,
            ];
        }

        return $lignes;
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
