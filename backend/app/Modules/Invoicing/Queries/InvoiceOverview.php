<?php

declare(strict_types=1);

namespace App\Modules\Invoicing\Queries;

use App\Modules\Invoicing\Enums\InvoiceKind;
use App\Modules\Invoicing\Enums\InvoiceStatus;
use App\Modules\Invoicing\Models\Invoice;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Shared\Http\ListWindow;
use Carbon\CarbonImmutable;

/**
 * Factures et avoirs non abandonnés : KPI, onglets exclusifs et lignes filtrées. Le reste dû se lit au grand livre.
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
        $lignes = $this->rows($today, $devise);
        $m = fn (int $montant): array => ['amount' => $montant, 'currency' => $devise];
        $onglets = ['all' => $lignes];

        foreach (['draft', 'sent', 'overdue', 'paid'] as $etat) {
            $onglets[$etat] = array_values(array_filter($lignes, fn (array $l): bool => $l['state'] === $etat));
        }

        $retenues = array_values(array_filter($onglets[$f['tab']], fn (array $l): bool => $this->keeps($l, $f)));
        $cle = fn (array $l): int|string|null => match ($f['sort']) {
            'due_on' => $l['due_on'],
            'total' => $l['total'],
            'party' => $l['party'],
            'number' => $l['number'],
            default => $l['issued_on'],
        };
        $descendant = $f['direction'] === null ? $f['sort'] === 'issued_on' || $f['sort'] === 'total' : $f['direction'] === 'desc';
        usort($retenues, fn (array $a, array $b): int => ListWindow::compare($cle($a), $cle($b), $descendant) ?: strcmp($b['id'], $a['id']));
        $fenetre = ListWindow::page($retenues, $f['page'], $f['per_page'], $today->toDateString());
        $mois = $today->format('Y-m');
        $duMois = array_values(array_filter($lignes, fn (array $l): bool => $l['kind'] === InvoiceKind::Invoice->value
            && ! in_array($l['state'], ['draft', 'cancelled'], true) && str_starts_with((string) $l['issued_on'], $mois)));
        $ouvertes = [...$onglets['sent'], ...$onglets['overdue']];
        $destinataires = [];

        foreach ($lignes as $l) {
            $destinataires[$l['party_id']] = (string) $l['party'];
        }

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
            ], $fenetre['rows']),
            'meta' => [
                ...$fenetre['meta'],
                'tabs' => array_map(count(...), $onglets),
                'kpis' => [
                    'invoiced' => ['month' => $mois, 'amount' => $m((int) array_sum(array_column($duMois, 'total'))), 'count' => count($duMois)],
                    'receivable' => ['amount' => $m((int) array_sum(array_column($ouvertes, 'outstanding'))), 'count' => count($ouvertes)],
                    'overdue' => ['amount' => $m((int) array_sum(array_column($onglets['overdue'], 'outstanding'))), 'count' => count($onglets['overdue'])],
                    'drafts' => ['amount' => $m((int) array_sum(array_column($onglets['draft'], 'total'))), 'count' => count($onglets['draft'])],
                ],
                'totals' => [
                    'total_net' => $m((int) array_sum(array_column($retenues, 'net'))),
                    'total_gross' => $m((int) array_sum(array_column($retenues, 'total'))),
                ],
                'choices' => ['recipients' => ListWindow::options($destinataires)],
            ],
        ];
    }

    /**
     * @return list<array{id: string, kind: string, number: string|null, party_id: string, party: string|null, is_mandant: bool, subject: string|null, issued_on: string|null, due_on: string|null, net: int, total: int, outstanding: int|null, status: string, state: string, sent_at: string|null, lock_version: int}>
     */
    private function rows(CarbonImmutable $today, string $devise): array
    {
        $factures = Invoice::query()->with('lines')->where('currency', $devise)->where('status', '!=', InvoiceStatus::Discarded->value)->get();

        if ($factures->isEmpty()) {
            return [];
        }

        $restes = $this->factures->outstanding($factures);
        $personnes = $this->parties->findMany(array_values(array_unique(array_map(strval(...), $factures->pluck('recipient_party_id')->all()))));
        $mandants = [];

        foreach ($this->mandats->records() as $mandat) {
            $mandants[$mandat->mandantPartyId] = true;
        }

        $lignes = [];

        foreach ($factures as $facture) {
            $echeance = $facture->due_on?->toDateString();
            $lignes[] = [
                'id' => $facture->id,
                'kind' => $facture->kind->value,
                'number' => $facture->number,
                'party_id' => $facture->recipient_party_id,
                'party' => ($personnes[$facture->recipient_party_id] ?? null)?->displayName,
                'is_mandant' => isset($mandants[$facture->recipient_party_id]),
                'subject' => $facture->lines->sortBy('position')->first()?->description,
                'issued_on' => $facture->issued_on?->toDateString(),
                'due_on' => $echeance,
                'net' => (int) $facture->total_net->getAmount(),
                'total' => (int) $facture->total_gross->getAmount(),
                'outstanding' => isset($restes[$facture->id]) ? max(0, (int) $restes[$facture->id]->getAmount()) : null,
                'status' => $facture->status->value,
                'state' => match (true) {
                    $facture->status === InvoiceStatus::Draft => 'draft',
                    $facture->status === InvoiceStatus::Cancelled => 'cancelled',
                    $facture->kind === InvoiceKind::CreditNote => 'credit_note',
                    $facture->status === InvoiceStatus::Paid => 'paid',
                    $echeance !== null && $echeance < $today->toDateString() => 'overdue',
                    default => 'sent',
                },
                'sent_at' => $facture->sent_at?->toIso8601String(),
                'lock_version' => $facture->lock_version,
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
        $textes = match ($f['in']) {
            'number' => [$l['number']],
            'party' => [$l['party']],
            'subject' => [$l['subject']],
            default => [$l['number'], $l['party'], $l['subject']],
        };

        return ListWindow::found($textes, $f['q'])
            && ($f['from'] === null || ($l['issued_on'] !== null && $l['issued_on'] >= $f['from']))
            && ($f['to'] === null || ($l['issued_on'] !== null && $l['issued_on'] <= $f['to']))
            && ($f['party'] === null || $l['party_id'] === $f['party'])
            && ($f['state'] === null || $l['state'] === $f['state'])
            && ($f['amount_min'] === null || $l['total'] >= $f['amount_min'])
            && ($f['amount_max'] === null || $l['total'] <= $f['amount_max']);
    }
}
