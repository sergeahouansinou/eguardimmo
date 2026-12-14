<?php

declare(strict_types=1);

namespace App\Modules\Charges\Queries;

use App\Modules\Catalog\Enums\VocabularyKey;
use App\Modules\Catalog\PublicApi\TermDirectory;
use App\Modules\Charges\Enums\ExpenseSettlement;
use App\Modules\Charges\Enums\ExpenseStatus;
use App\Modules\Charges\Models\Expense;
use App\Modules\Maintenance\Data\SupplierBillData;
use App\Modules\Maintenance\PublicApi\SupplierInvoiceDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Shared\Http\ListWindow;
use Carbon\CarbonImmutable;

/**
 * Dépenses saisies et factures fournisseurs des interventions, dans une même liste : KPI, onglets et filtres.
 */
final readonly class ExpenseOverview
{
    public function __construct(
        private SupplierInvoiceDirectory $factures,
        private UnitDirectory $lots,
        private PartyDirectory $parties,
        private TermDirectory $termes,
        private OrganizationDirectory $organisation,
    ) {}

    /**
     * @param  array{tab: string, q: string|null, in: string, from: string|null, to: string|null, category: string|null, property: string|null, mandant: string|null, supplier: string|null, settlement: string|null, sort: string, direction: string|null, page: int, per_page: int}  $f
     * @return array{data: list<array<string, mixed>>, meta: array<string, mixed>}
     */
    public function of(array $f, CarbonImmutable $today): array
    {
        $devise = $this->organisation->currency()->getCode();
        $lignes = $this->rows($devise);
        $m = fn (int $montant): array => ['amount' => $montant, 'currency' => $devise];
        $onglets = ['all' => $lignes];

        foreach (['to_approve', 'to_pay', 'paid'] as $etat) {
            $onglets[$etat] = array_values(array_filter($lignes, fn (array $l): bool => $l['state'] === $etat));
        }

        $retenues = array_values(array_filter($onglets[$f['tab']], fn (array $l): bool => $this->keeps($l, $f)));
        $cle = fn (array $l): int|string|null => match ($f['sort']) {
            'supplier' => $l['supplier_name'],
            'amount' => $l['amount'],
            default => $l['date'],
        };
        $descendant = $f['direction'] === null ? $f['sort'] !== 'supplier' : $f['direction'] === 'desc';
        usort($retenues, fn (array $a, array $b): int => ListWindow::compare($cle($a), $cle($b), $descendant) ?: strcmp($b['id'], $a['id']));
        $fenetre = ListWindow::page($retenues, $f['page'], $f['per_page'], $today->toDateString());
        $mois = $today->format('Y-m');
        $duMois = array_values(array_filter($lignes, fn (array $l): bool => str_starts_with($l['date'], $mois) && $l['state'] !== 'to_approve'));
        $depensees = array_values(array_filter($duMois, fn (array $l): bool => $l['state'] === 'paid'));
        $choix = ['categories' => [], 'properties' => [], 'mandants' => [], 'suppliers' => []];

        foreach ($lignes as $l) {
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
                ...$fenetre['meta'],
                'tabs' => array_map(count(...), $onglets),
                'kpis' => [
                    'spent' => ['month' => $mois, 'amount' => $m((int) array_sum(array_column($depensees, 'amount'))), 'count' => count($depensees)],
                    'to_pay' => ['amount' => $m((int) array_sum(array_column($onglets['to_pay'], 'outstanding'))), 'count' => count($onglets['to_pay'])],
                    'to_approve' => ['amount' => $m((int) array_sum(array_column($onglets['to_approve'], 'amount'))), 'count' => count($onglets['to_approve'])],
                    'recoverable' => ['month' => $mois, 'amount' => $m((int) array_sum(array_column($duMois, 'recoverable')))],
                ],
                'totals' => ['amount' => $m((int) array_sum(array_column($retenues, 'amount')))],
                'choices' => array_map(ListWindow::options(...), $choix),
            ],
        ];
    }

    /**
     * @return list<array{source: string, id: string, intervention: array{id: string, title: string}|null, date: string, due_on: string|null, reference: string|null, supplier_id: string|null, supplier_name: string|null, property_id: string|null, property_name: string|null, unit_id: string|null, unit_reference: string|null, mandant_id: string|null, mandant_name: string|null, category_id: string, category: string, amount: int, outstanding: int|null, recoverable: int|null, rubric: string|null, state: string, settlement: string|null, lock_version: int|null}>
     */
    private function rows(string $devise): array
    {
        $depenses = Expense::query()->where('currency', $devise)->where('status', '!=', ExpenseStatus::Cancelled->value)->get();
        $recues = array_values(array_filter($this->factures->billed(), fn (SupplierBillData $b): bool => $b->currency === $devise));

        if ($depenses->isEmpty() && $recues === []) {
            return [];
        }

        $lots = $this->lots->findMany(array_values(array_unique(array_filter([
            ...array_map(fn (Expense $e): ?string => $e->unit_id, array_values($depenses->all())),
            ...array_map(fn (SupplierBillData $b): ?string => $b->unitId, $recues),
        ]))));
        $biens = $this->lots->propertyNames(array_values(array_unique(array_filter([
            ...array_map(fn (Expense $e): string => $e->property_id, array_values($depenses->all())),
            ...array_map(fn (SupplierBillData $b): ?string => $b->propertyId, $recues),
        ]))));
        $personnes = $this->parties->findMany(array_values(array_unique(array_filter([
            ...array_map(fn (Expense $e): ?string => $e->payee_party_id, array_values($depenses->all())),
            ...array_map(fn (Expense $e): ?string => $e->mandant_party_id, array_values($depenses->all())),
            ...array_map(fn (SupplierBillData $b): string => $b->supplierPartyId, $recues),
            ...array_map(fn (SupplierBillData $b): ?string => $b->mandantPartyId, $recues),
        ]))));
        $categories = $this->termes->findMany(array_map(fn (Expense $e): string => $e->category_term_id, array_values($depenses->all())), VocabularyKey::ExpenseCategory);
        $natures = $this->termes->findMany(array_map(fn (SupplierBillData $b): string => $b->natureTermId, $recues), VocabularyKey::InterventionNature);
        $nom = fn (?string $id): ?string => $id === null ? null : ($personnes[$id] ?? null)?->displayName;
        $lignes = [];

        foreach ($depenses as $depense) {
            $lignes[] = [
                'source' => 'expense',
                'id' => $depense->id,
                'intervention' => null,
                'date' => $depense->document_on->toDateString(),
                'due_on' => null,
                'reference' => $depense->reference,
                'supplier_id' => $depense->payee_party_id,
                'supplier_name' => $nom($depense->payee_party_id) ?? $depense->payee_label,
                'property_id' => $depense->property_id,
                'property_name' => $biens[$depense->property_id] ?? null,
                'unit_id' => $depense->unit_id,
                'unit_reference' => $depense->unit_id === null ? null : ($lots[$depense->unit_id] ?? null)?->reference,
                'mandant_id' => $depense->mandant_party_id,
                'mandant_name' => $nom($depense->mandant_party_id),
                'category_id' => $depense->category_term_id,
                'category' => $categories[$depense->category_term_id]->label(),
                'amount' => (int) $depense->total_gross->getAmount(),
                'outstanding' => null,
                'recoverable' => (int) $depense->recoverable_amount->getAmount(),
                'rubric' => $depense->recoverable_rubric,
                'state' => match (true) {
                    $depense->status === ExpenseStatus::PendingApproval => 'to_approve',
                    $depense->settlement === ExpenseSettlement::None => 'recorded',
                    default => 'paid',
                },
                'settlement' => $depense->settlement->value,
                'lock_version' => $depense->lock_version,
            ];
        }

        foreach ($recues as $recue) {
            $lignes[] = [
                'source' => 'supplier_invoice',
                'id' => $recue->invoiceId,
                'intervention' => ['id' => $recue->interventionId, 'title' => $recue->interventionTitle],
                'date' => $recue->invoiceOn,
                'due_on' => $recue->dueOn,
                'reference' => $recue->number,
                'supplier_id' => $recue->supplierPartyId,
                'supplier_name' => $nom($recue->supplierPartyId),
                'property_id' => $recue->propertyId,
                'property_name' => $recue->propertyId === null ? null : ($biens[$recue->propertyId] ?? null),
                'unit_id' => $recue->unitId,
                'unit_reference' => $recue->unitId === null ? null : ($lots[$recue->unitId] ?? null)?->reference,
                'mandant_id' => $recue->mandantPartyId,
                'mandant_name' => $nom($recue->mandantPartyId),
                'category_id' => $recue->natureTermId,
                'category' => $natures[$recue->natureTermId]->label(),
                'amount' => $recue->gross,
                'outstanding' => $recue->outstanding,
                'recoverable' => null,
                'rubric' => null,
                'state' => $recue->outstanding > 0 ? 'to_pay' : 'paid',
                'settlement' => null,
                'lock_version' => null,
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
            'supplier' => [$l['supplier_name']],
            'property' => [$l['property_name'], $l['unit_reference']],
            'category' => [$l['category']],
            default => [$l['supplier_name'], $l['property_name'], $l['unit_reference'], $l['category'], $l['reference']],
        };

        return ListWindow::found($textes, $f['q'])
            && ($f['from'] === null || $l['date'] >= $f['from'])
            && ($f['to'] === null || $l['date'] <= $f['to'])
            && ($f['category'] === null || $l['category_id'] === $f['category'])
            && ($f['property'] === null || $l['property_id'] === $f['property'])
            && ($f['mandant'] === null || $l['mandant_id'] === $f['mandant'])
            && ($f['supplier'] === null || $l['supplier_id'] === $f['supplier'])
            && ($f['settlement'] === null || $l['settlement'] === $f['settlement']);
    }
}
