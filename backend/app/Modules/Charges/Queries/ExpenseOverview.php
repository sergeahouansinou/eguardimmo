<?php

declare(strict_types=1);

namespace App\Modules\Charges\Queries;

use App\Modules\Charges\Enums\ExpenseSettlement;
use App\Modules\Charges\Enums\ExpenseStatus;
use App\Modules\Maintenance\Data\SupplierBillData;
use App\Modules\Maintenance\PublicApi\SupplierInvoiceDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Shared\Http\ListWindow;
use Carbon\CarbonImmutable;

/**
 * Dépenses saisies et factures fournisseurs des interventions, dans une même liste : KPI, onglets et filtres.
 * Les dépenses sont comptées, filtrées et paginées en SQL ; les factures fournisseurs sont toutes lues, leur état venant du grand livre.
 */
final readonly class ExpenseOverview
{
    public function __construct(
        private SupplierInvoiceDirectory $factures,
        private OrganizationDirectory $organisation,
        private ExpenseSelection $selection,
        private ExpenseLines $lignes,
        private ExpenseWindow $page,
    ) {}

    /**
     * @param  array{tab: string, q: string|null, in: string, from: string|null, to: string|null, category: string|null, property: string|null, mandant: string|null, supplier: string|null, settlement: string|null, sort: string, direction: string|null, page: int, per_page: int}  $f
     * @return array{data: list<array<string, mixed>>, meta: array<string, mixed>}
     */
    public function of(array $f, CarbonImmutable $today): array
    {
        $devise = $this->organisation->currency()->getCode();
        $mois = $today->format('Y-m');
        $m = fn (int $montant): array => ['amount' => $montant, 'currency' => $devise];
        $recues = array_values(array_filter($this->factures->billed(), fn (SupplierBillData $b): bool => $b->currency === $devise));
        $ref = $this->lignes->references($devise, $recues);
        $factures = $this->lignes->billRows($recues, $ref);
        $k = $this->figures($devise, $today);
        $onglets = $k['tabs'];
        $aPayer = array_values(array_filter($factures, fn (array $l): bool => $l['state'] === 'to_pay'));

        foreach ($factures as $l) {
            $onglets['all']++;
            $onglets[$l['state']]++;

            if ($l['state'] === 'paid' && str_starts_with($l['date'], $mois)) {
                $k['spent_amount'] += $l['amount'];
                $k['spent_count']++;
            }
        }

        $fenetre = $this->page->window($f, $devise, $ref, $factures);
        $choix = ['categories' => [], 'properties' => [], 'mandants' => [], 'suppliers' => []];

        foreach ($ref['used']['category'] as $id) {
            $choix['categories'][$id] = $ref['categories'][$id]->label();
        }

        foreach ($ref['used']['property'] as $id) {
            $choix['properties'][$id] = (string) ($ref['properties'][$id] ?? null);
        }

        foreach ($ref['used']['mandant'] as $id) {
            $choix['mandants'][$id] = (string) ($ref['parties'][$id] ?? null)?->displayName;
        }

        foreach ($ref['used']['supplier'] as $id) {
            $choix['suppliers'][$id] = (string) ($ref['parties'][$id] ?? null)?->displayName;
        }

        foreach ($factures as $l) {
            $choix['categories'][$l['category_id']] = $l['category'];
            $l['property_id'] === null ?: $choix['properties'][$l['property_id']] = (string) $l['property_name'];
            $l['mandant_id'] === null ?: $choix['mandants'][$l['mandant_id']] = (string) $l['mandant_name'];
            $l['supplier_id'] === null ?: $choix['suppliers'][$l['supplier_id']] = (string) $l['supplier_name'];
        }

        return [
            'data' => array_map(fn (array $l): array => [
                'source' => $l['source'],
                'id' => $l['id'],
                'intervention' => $l['intervention'],
                'date' => $l['date'],
                'due_on' => $l['due_on'],
                'reference' => $l['reference'],
                'supplier' => ['id' => $l['supplier_id'], 'name' => $l['supplier_name']],
                'property' => $l['property_id'] === null ? null : ['id' => $l['property_id'], 'name' => $l['property_name']],
                'unit' => $l['unit_id'] === null ? null : ['id' => $l['unit_id'], 'reference' => $l['unit_reference']],
                'mandant' => $l['mandant_id'] === null ? null : ['id' => $l['mandant_id'], 'name' => $l['mandant_name']],
                'category' => ['id' => $l['category_id'], 'label' => $l['category']],
                'amount' => $m($l['amount']),
                'outstanding' => $l['outstanding'] === null ? null : $m($l['outstanding']),
                'recoverable' => $l['recoverable'] === null ? null : [
                    'state' => match (true) {
                        $l['recoverable'] === 0 => 'none',
                        $l['recoverable'] >= $l['amount'] => 'full',
                        default => 'partial',
                    },
                    'amount' => $m($l['recoverable']),
                    'rubric' => $l['rubric'],
                ],
                'state' => $l['state'],
                'settlement' => $l['settlement'],
                'lock_version' => $l['lock_version'],
            ], $fenetre['rows']),
            'meta' => [
                ...ListWindow::meta($fenetre['total'], $f['page'], $f['per_page'], $today->toDateString()),
                'tabs' => $onglets,
                'kpis' => [
                    'spent' => ['month' => $mois, 'amount' => $m($k['spent_amount']), 'count' => $k['spent_count']],
                    'to_pay' => ['amount' => $m((int) array_sum(array_column($aPayer, 'outstanding'))), 'count' => count($aPayer)],
                    'to_approve' => ['amount' => $m($k['to_approve_amount']), 'count' => $onglets['to_approve']],
                    'recoverable' => ['month' => $mois, 'amount' => $m($k['recoverable'])],
                ],
                'totals' => ['amount' => $m($fenetre['amount'])],
                'choices' => array_map(ListWindow::options(...), $choix),
            ],
        ];
    }

    /**
     * @return array{tabs: array{all: int, to_approve: int, to_pay: int, paid: int}, spent_amount: int, spent_count: int, to_approve_amount: int, recoverable: int}
     */
    private function figures(string $devise, CarbonImmutable $today): array
    {
        $debut = $today->startOfMonth()->toDateString();
        $fin = $today->startOfMonth()->addMonth()->toDateString();
        $groupes = $this->selection->base($devise)
            ->selectRaw(
                'status, settlement, count(*) as nombre, sum(total_gross) as montant, '
                .'sum(case when document_on >= ? and document_on < ? then 1 else 0 end) as nombre_mois, '
                .'sum(case when document_on >= ? and document_on < ? then total_gross else 0 end) as montant_mois, '
                .'sum(case when document_on >= ? and document_on < ? then recoverable_amount else 0 end) as recuperable_mois',
                [$debut, $fin, $debut, $fin, $debut, $fin],
            )
            ->groupBy('status', 'settlement')
            ->toBase()->get();
        $k = ['tabs' => ['all' => 0, 'to_approve' => 0, 'to_pay' => 0, 'paid' => 0], 'spent_amount' => 0, 'spent_count' => 0, 'to_approve_amount' => 0, 'recoverable' => 0];

        foreach ($groupes as $g) {
            $etat = $this->selection->state(ExpenseStatus::from((string) $g->status), ExpenseSettlement::from((string) $g->settlement));
            $k['tabs']['all'] += (int) $g->nombre;

            if (isset($k['tabs'][$etat])) {
                $k['tabs'][$etat] += (int) $g->nombre;
            }

            if ($etat === 'paid') {
                $k['spent_amount'] += (int) $g->montant_mois;
                $k['spent_count'] += (int) $g->nombre_mois;
            }

            if ($etat === 'to_approve') {
                $k['to_approve_amount'] += (int) $g->montant;
            } else {
                $k['recoverable'] += (int) $g->recuperable_mois;
            }
        }

        return $k;
    }
}
