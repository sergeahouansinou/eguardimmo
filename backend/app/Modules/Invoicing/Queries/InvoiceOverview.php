<?php

declare(strict_types=1);

namespace App\Modules\Invoicing\Queries;

use App\Modules\Invoicing\Enums\InvoiceKind;
use App\Modules\Invoicing\Enums\InvoiceStatus;
use App\Modules\Invoicing\Models\Invoice;
use App\Modules\Invoicing\Models\InvoiceLine;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Shared\Http\ListWindow;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;

/**
 * Factures et avoirs non abandonnés : KPI, onglets exclusifs et lignes filtrées. Le reste dû se lit au grand livre.
 * Compteurs, totaux et page sont calculés en SQL ; seules la recherche texte et les tris par nom ou numéro passent en PHP.
 */
final readonly class InvoiceOverview
{
    public function __construct(
        private Invoices $factures,
        private PartyDirectory $parties,
        private MandateDirectory $mandats,
        private OrganizationDirectory $organisation,
    ) {}

    /**
     * @param  array{tab: string, q: string|null, in: string, from: string|null, to: string|null, party: string|null, state: string|null, amount_min: int|null, amount_max: int|null, sort: string, direction: string|null, page: int, per_page: int}  $f
     * @return array{data: list<array<string, mixed>>, meta: array<string, mixed>}
     */
    public function of(array $f, CarbonImmutable $today): array
    {
        $devise = $this->organisation->currency()->getCode();
        $jour = $today->toDateString();
        $mois = $today->format('Y-m');
        $m = fn (int $montant): array => ['amount' => $montant, 'currency' => $devise];
        ['tabs' => $onglets, 'drafts' => $brouillons] = $this->tabs($devise, $jour);
        $noms = $this->recipientNames($devise);
        ['ids' => $ids, 'total' => $total, 'net' => $net, 'gross' => $brut] = $this->window($f, $devise, $jour, $noms);
        $emises = $this->issuedIn($devise, $today);
        $dues = $this->receivables($devise, $jour);

        return [
            'data' => array_map(fn (array $l): array => [
                'id' => $l['id'],
                'kind' => $l['kind'],
                'number' => $l['number'],
                'recipient' => ['id' => $l['party_id'], 'name' => $l['party'], 'is_mandant' => $l['is_mandant']],
                'subject' => $l['subject'],
                'issued_on' => $l['issued_on'],
                'due_on' => $l['due_on'],
                'total_net' => $m($l['net']),
                'total_gross' => $m($l['total']),
                'outstanding' => $l['outstanding'] === null ? null : $m($l['outstanding']),
                'status' => $l['status'],
                'state' => $l['state'],
                'sent_at' => $l['sent_at'],
                'lock_version' => $l['lock_version'],
            ], $this->rows($ids, $jour, $noms)),
            'meta' => [
                ...ListWindow::meta($total, $f['page'], $f['per_page'], $jour),
                'tabs' => $onglets,
                'kpis' => [
                    'invoiced' => ['month' => $mois, 'amount' => $m($emises['amount']), 'count' => $emises['count']],
                    'receivable' => ['amount' => $m($dues['sent']['amount'] + $dues['overdue']['amount']), 'count' => $dues['sent']['count'] + $dues['overdue']['count']],
                    'overdue' => ['amount' => $m($dues['overdue']['amount']), 'count' => $dues['overdue']['count']],
                    'drafts' => ['amount' => $m($brouillons), 'count' => $onglets['draft']],
                ],
                'totals' => [
                    'total_net' => $m($net),
                    'total_gross' => $m($brut),
                ],
                'choices' => ['recipients' => ListWindow::options($noms)],
            ],
        ];
    }

    /**
     * @return Builder<Invoice>
     */
    private function base(string $devise): Builder
    {
        return Invoice::query()->where('currency', $devise)->where('status', '!=', InvoiceStatus::Discarded->value);
    }

    private function state(InvoiceStatus $statut, InvoiceKind $type, bool $echue): string
    {
        return match (true) {
            $statut === InvoiceStatus::Draft => 'draft',
            $statut === InvoiceStatus::Cancelled => 'cancelled',
            $type === InvoiceKind::CreditNote => 'credit_note',
            $statut === InvoiceStatus::Paid => 'paid',
            $echue => 'overdue',
            default => 'sent',
        };
    }

    /**
     * Traduction SQL de `state()`.
     *
     * @param  Builder<Invoice>  $q
     */
    private function inState(Builder $q, string $etat, string $jour): void
    {
        $ouvertes = array_map(fn (InvoiceStatus $s): string => $s->value, InvoiceStatus::open());

        match ($etat) {
            'draft' => $q->where('status', InvoiceStatus::Draft->value),
            'cancelled' => $q->where('status', InvoiceStatus::Cancelled->value),
            'credit_note' => $q->where('kind', InvoiceKind::CreditNote->value)->whereNotIn('status', [InvoiceStatus::Draft->value, InvoiceStatus::Cancelled->value]),
            'paid' => $q->where('kind', InvoiceKind::Invoice->value)->where('status', InvoiceStatus::Paid->value),
            'overdue' => $q->where('kind', InvoiceKind::Invoice->value)->whereIn('status', $ouvertes)->where('due_on', '<', $jour),
            default => $q->where('kind', InvoiceKind::Invoice->value)->whereIn('status', $ouvertes)
                ->where(fn (Builder $d) => $d->whereNull('due_on')->orWhere('due_on', '>=', $jour)),
        };
    }

    /**
     * @return array{tabs: array{all: int, draft: int, sent: int, overdue: int, paid: int}, drafts: int}
     */
    private function tabs(string $devise, string $jour): array
    {
        $groupes = $this->base($devise)
            ->selectRaw('status, kind, case when due_on < ? then 1 else 0 end as echue, count(*) as nombre, sum(total_gross) as brut', [$jour])
            ->groupBy('status', 'kind', 'echue')
            ->toBase()->get();
        $onglets = ['all' => 0, 'draft' => 0, 'sent' => 0, 'overdue' => 0, 'paid' => 0];
        $brouillons = 0;

        foreach ($groupes as $g) {
            $etat = $this->state(InvoiceStatus::from((string) $g->status), InvoiceKind::from((string) $g->kind), (int) $g->echue === 1);
            $onglets['all'] += (int) $g->nombre;

            if (isset($onglets[$etat])) {
                $onglets[$etat] += (int) $g->nombre;
            }

            $brouillons += $etat === 'draft' ? (int) $g->brut : 0;
        }

        return ['tabs' => $onglets, 'drafts' => $brouillons];
    }

    /**
     * @return array<string, string> nom par identifiant de destinataire, dans l'ordre de sa première pièce
     */
    private function recipientNames(string $devise): array
    {
        $ids = array_values(array_map(strval(...), $this->base($devise)->groupBy('recipient_party_id')->orderByRaw('min(id)')->toBase()->pluck('recipient_party_id')->all()));
        $personnes = $this->parties->findMany($ids);
        $noms = [];

        foreach ($ids as $id) {
            $noms[$id] = (string) ($personnes[$id] ?? null)?->displayName;
        }

        return $noms;
    }

    /**
     * @param  array{tab: string, q: string|null, in: string, from: string|null, to: string|null, party: string|null, state: string|null, amount_min: int|null, amount_max: int|null, sort: string, direction: string|null, page: int, per_page: int}  $f
     * @return Builder<Invoice>
     */
    private function filtered(array $f, string $devise, string $jour): Builder
    {
        return $this->base($devise)
            ->when($f['tab'] !== 'all', fn (Builder $q) => $this->inState($q, $f['tab'], $jour))
            ->when($f['state'] !== null, fn (Builder $q) => $this->inState($q, (string) $f['state'], $jour))
            ->when($f['from'] !== null, fn (Builder $q) => $q->where('issued_on', '>=', $f['from']))
            ->when($f['to'] !== null, fn (Builder $q) => $q->where('issued_on', '<', ListWindow::dayAfter((string) $f['to'])))
            ->when($f['party'] !== null, fn (Builder $q) => $q->where('recipient_party_id', $f['party']))
            ->when($f['amount_min'] !== null, fn (Builder $q) => $q->where('total_gross', '>=', $f['amount_min']))
            ->when($f['amount_max'] !== null, fn (Builder $q) => $q->where('total_gross', '<=', $f['amount_max']));
    }

    /**
     * @param  array{tab: string, q: string|null, in: string, from: string|null, to: string|null, party: string|null, state: string|null, amount_min: int|null, amount_max: int|null, sort: string, direction: string|null, page: int, per_page: int}  $f
     * @param  array<string, string>  $noms
     * @return array{ids: list<string>, total: int, net: int, gross: int}
     */
    private function window(array $f, string $devise, string $jour, array $noms): array
    {
        $requete = $this->filtered($f, $devise, $jour);
        $descendant = $f['direction'] === null ? $f['sort'] === 'issued_on' || $f['sort'] === 'total' : $f['direction'] === 'desc';
        $debut = ($f['page'] - 1) * $f['per_page'];
        [$colonne, $absentes] = match ($f['sort']) {
            'issued_on' => ['issued_on', 'case when issued_on is null then 1 else 0 end'],
            'due_on' => ['due_on', 'case when due_on is null then 1 else 0 end'],
            'total' => ['total_gross', null],
            default => [null, null],
        };

        if ($f['q'] === null && $colonne !== null) {
            $sommes = (clone $requete)->selectRaw('count(*) as nombre, sum(total_net) as net, sum(total_gross) as brut')->toBase()->first();
            $ids = $requete
                ->when($absentes !== null, fn (Builder $q) => $q->orderByRaw((string) $absentes))
                ->orderBy($colonne, $descendant ? 'desc' : 'asc')
                ->orderByDesc('id')
                ->offset($debut)
                ->limit($f['per_page'])
                ->toBase()->pluck('id')->all();

            return ['ids' => array_values(array_map(strval(...), $ids)), 'total' => (int) ($sommes->nombre ?? 0), 'net' => (int) ($sommes->net ?? 0), 'gross' => (int) ($sommes->brut ?? 0)];
        }

        $requete->select(['id', 'number', 'recipient_party_id', 'issued_on', 'due_on', 'total_net', 'total_gross']);

        if ($f['q'] !== null && in_array($f['in'], ['all', 'subject'], true)) {
            $requete->addSelect(['subject' => InvoiceLine::query()->select('description')->whereColumn('invoice_id', 'invoices.id')->orderBy('position')->limit(1)]);
        }

        $jourDe = fn (mixed $valeur): ?string => $valeur === null ? null : substr((string) $valeur, 0, 10);
        $retenues = [];

        foreach ($requete->toBase()->get() as $c) {
            $numero = $c->number === null ? null : (string) $c->number;
            $nom = $noms[(string) $c->recipient_party_id] ?? null;
            $textes = match ($f['in']) {
                'number' => [$numero],
                'party' => [$nom],
                'subject' => [$c->subject ?? null],
                default => [$numero, $nom, $c->subject ?? null],
            };

            if (ListWindow::found($textes, $f['q'])) {
                $retenues[] = [
                    'id' => (string) $c->id,
                    'net' => (int) $c->total_net,
                    'gross' => (int) $c->total_gross,
                    'key' => match ($f['sort']) {
                        'due_on' => $jourDe($c->due_on),
                        'total' => (int) $c->total_gross,
                        'party' => $nom,
                        'number' => $numero,
                        default => $jourDe($c->issued_on),
                    },
                ];
            }
        }

        usort($retenues, fn (array $a, array $b): int => ListWindow::compare($a['key'], $b['key'], $descendant) ?: strcmp($b['id'], $a['id']));

        return [
            'ids' => array_column(array_slice($retenues, $debut, $f['per_page']), 'id'),
            'total' => count($retenues),
            'net' => (int) array_sum(array_column($retenues, 'net')),
            'gross' => (int) array_sum(array_column($retenues, 'gross')),
        ];
    }

    /**
     * @return array{count: int, amount: int}
     */
    private function issuedIn(string $devise, CarbonImmutable $today): array
    {
        $somme = $this->base($devise)
            ->where('kind', InvoiceKind::Invoice->value)
            ->whereNotIn('status', [InvoiceStatus::Draft->value, InvoiceStatus::Cancelled->value])
            ->where('issued_on', '>=', $today->startOfMonth()->toDateString())
            ->where('issued_on', '<', $today->startOfMonth()->addMonth()->toDateString())
            ->selectRaw('count(*) as nombre, sum(total_gross) as brut')
            ->toBase()->first();

        return ['count' => (int) ($somme->nombre ?? 0), 'amount' => (int) ($somme->brut ?? 0)];
    }

    /**
     * Reste dû des seules factures ouvertes.
     *
     * @return array{sent: array{count: int, amount: int}, overdue: array{count: int, amount: int}}
     */
    private function receivables(string $devise, string $jour): array
    {
        $ouvertes = $this->base($devise)
            ->where('kind', InvoiceKind::Invoice->value)
            ->whereIn('status', array_map(fn (InvoiceStatus $s): string => $s->value, InvoiceStatus::open()))
            ->get(['id', 'kind', 'status', 'currency', 'due_on']);
        $restes = $this->factures->outstanding($ouvertes);
        $dues = ['sent' => ['count' => 0, 'amount' => 0], 'overdue' => ['count' => 0, 'amount' => 0]];

        foreach ($ouvertes as $facture) {
            $etat = $facture->due_on !== null && $facture->due_on->toDateString() < $jour ? 'overdue' : 'sent';
            $dues[$etat]['count']++;
            $dues[$etat]['amount'] += isset($restes[$facture->id]) ? max(0, (int) $restes[$facture->id]->getAmount()) : 0;
        }

        return $dues;
    }

    /**
     * @param  list<string>  $ids  page demandée, dans l'ordre d'affichage
     * @param  array<string, string>  $noms
     * @return list<array{id: string, kind: string, number: string|null, party_id: string, party: string|null, is_mandant: bool, subject: string|null, issued_on: string|null, due_on: string|null, net: int, total: int, outstanding: int|null, status: string, state: string, sent_at: string|null, lock_version: int}>
     */
    private function rows(array $ids, string $jour, array $noms): array
    {
        if ($ids === []) {
            return [];
        }

        $factures = Invoice::query()->with('lines')->whereIn('id', $ids)->get()->keyBy('id');
        $restes = $this->factures->outstanding($factures);
        $mandants = [];

        foreach ($this->mandats->records() as $mandat) {
            $mandants[$mandat->mandantPartyId] = true;
        }

        $lignes = [];

        foreach ($ids as $id) {
            $facture = $factures->get($id);

            if ($facture === null) {
                continue;
            }

            $echeance = $facture->due_on?->toDateString();
            $lignes[] = [
                'id' => $facture->id,
                'kind' => $facture->kind->value,
                'number' => $facture->number,
                'party_id' => $facture->recipient_party_id,
                'party' => $noms[$facture->recipient_party_id] ?? null,
                'is_mandant' => isset($mandants[$facture->recipient_party_id]),
                'subject' => $facture->lines->sortBy('position')->first()?->description,
                'issued_on' => $facture->issued_on?->toDateString(),
                'due_on' => $echeance,
                'net' => (int) $facture->total_net->getAmount(),
                'total' => (int) $facture->total_gross->getAmount(),
                'outstanding' => isset($restes[$facture->id]) ? max(0, (int) $restes[$facture->id]->getAmount()) : null,
                'status' => $facture->status->value,
                'state' => $this->state($facture->status, $facture->kind, $echeance !== null && $echeance < $jour),
                'sent_at' => $facture->sent_at?->toIso8601String(),
                'lock_version' => $facture->lock_version,
            ];
        }

        return $lignes;
    }
}
