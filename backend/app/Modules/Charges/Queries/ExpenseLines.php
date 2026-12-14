<?php

declare(strict_types=1);

namespace App\Modules\Charges\Queries;

use App\Modules\Catalog\Data\TermData;
use App\Modules\Catalog\Enums\VocabularyKey;
use App\Modules\Catalog\PublicApi\TermDirectory;
use App\Modules\Charges\Models\Expense;
use App\Modules\Maintenance\Data\SupplierBillData;
use App\Modules\Parties\Data\PartyData;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;

/**
 * Libellés et lignes complètes de la liste des dépenses.
 *
 * @phpstan-type References array{used: array{category: list<string>, property: list<string>, mandant: list<string>, supplier: list<string>}, properties: array<string, string>, parties: array<string, PartyData>, categories: array<string, TermData>, natures: array<string, TermData>}
 */
final readonly class ExpenseLines
{
    public function __construct(
        private UnitDirectory $lots,
        private PartyDirectory $parties,
        private TermDirectory $termes,
        private ExpenseSelection $selection,
    ) {}

    /**
     * Libellés des seuls biens, personnes et catégories cités, chacun lu une fois.
     *
     * @param  list<SupplierBillData>  $recues
     * @return References
     */
    public function references(string $devise, array $recues): array
    {
        $distincts = fn (string $colonne): array => array_values(array_map(strval(...), $this->selection->base($devise)->whereNotNull($colonne)->groupBy($colonne)->orderByRaw('min(id)')->toBase()->pluck($colonne)->all()));
        $utilises = [
            'category' => $distincts('category_term_id'),
            'property' => $distincts('property_id'),
            'mandant' => $distincts('mandant_party_id'),
            'supplier' => $distincts('payee_party_id'),
        ];
        $tous = fn (array ...$listes): array => array_values(array_unique(array_filter(array_merge(...$listes))));

        return [
            'used' => $utilises,
            'properties' => $this->lots->propertyNames($tous($utilises['property'], array_map(fn (SupplierBillData $b): ?string => $b->propertyId, $recues))),
            'parties' => $this->parties->findMany($tous(
                $utilises['supplier'],
                $utilises['mandant'],
                array_map(fn (SupplierBillData $b): string => $b->supplierPartyId, $recues),
                array_map(fn (SupplierBillData $b): ?string => $b->mandantPartyId, $recues),
            )),
            'categories' => $this->termes->findMany($utilises['category'], VocabularyKey::ExpenseCategory),
            'natures' => $this->termes->findMany(array_map(fn (SupplierBillData $b): string => $b->natureTermId, $recues), VocabularyKey::InterventionNature),
        ];
    }

    /**
     * @param  list<string|null>  $ids
     * @return array<string, string> référence par identifiant de lot
     */
    public function unitReferences(array $ids): array
    {
        return array_map(fn ($lot): string => $lot->reference, $this->lots->findMany(array_values(array_unique(array_filter($ids)))));
    }

    /**
     * @param  list<SupplierBillData>  $recues
     * @param  References  $ref
     * @return list<array{source: string, id: string, intervention: array{id: string, title: string}|null, date: string, due_on: string|null, reference: string|null, supplier_id: string|null, supplier_name: string|null, property_id: string|null, property_name: string|null, unit_id: string|null, unit_reference: string|null, mandant_id: string|null, mandant_name: string|null, category_id: string, category: string, amount: int, outstanding: int|null, recoverable: int|null, rubric: string|null, state: string, settlement: string|null, lock_version: int|null}>
     */
    public function billRows(array $recues, array $ref): array
    {
        $lots = $this->unitReferences(array_map(fn (SupplierBillData $b): ?string => $b->unitId, $recues));
        $nom = fn (?string $id): ?string => $id === null ? null : ($ref['parties'][$id] ?? null)?->displayName;

        return array_map(fn (SupplierBillData $recue): array => [
            'source' => 'supplier_invoice',
            'id' => $recue->invoiceId,
            'intervention' => ['id' => $recue->interventionId, 'title' => $recue->interventionTitle],
            'date' => $recue->invoiceOn,
            'due_on' => $recue->dueOn,
            'reference' => $recue->number,
            'supplier_id' => $recue->supplierPartyId,
            'supplier_name' => $nom($recue->supplierPartyId),
            'property_id' => $recue->propertyId,
            'property_name' => $recue->propertyId === null ? null : ($ref['properties'][$recue->propertyId] ?? null),
            'unit_id' => $recue->unitId,
            'unit_reference' => $recue->unitId === null ? null : ($lots[$recue->unitId] ?? null),
            'mandant_id' => $recue->mandantPartyId,
            'mandant_name' => $nom($recue->mandantPartyId),
            'category_id' => $recue->natureTermId,
            'category' => $ref['natures'][$recue->natureTermId]->label(),
            'amount' => $recue->gross,
            'outstanding' => $recue->outstanding,
            'recoverable' => null,
            'rubric' => null,
            'state' => $recue->outstanding > 0 ? 'to_pay' : 'paid',
            'settlement' => null,
            'lock_version' => null,
        ], $recues);
    }

    /**
     * Charge les seules dépenses de la page ; les factures fournisseurs sont déjà complètes.
     *
     * @param  list<array<string, mixed>>  $page
     * @param  References  $ref
     * @return list<array<string, mixed>>
     */
    public function hydrate(array $page, array $ref): array
    {
        $ids = array_column(array_filter($page, fn (array $l): bool => $l['source'] === 'expense'), 'id');

        if ($ids === []) {
            return $page;
        }

        $depenses = Expense::query()->whereIn('id', $ids)->get()->keyBy('id');
        $lots = $this->unitReferences(array_values($depenses->pluck('unit_id')->all()));
        $nom = fn (?string $id): ?string => $id === null ? null : ($ref['parties'][$id] ?? null)?->displayName;
        $lignes = [];

        foreach ($page as $l) {
            if ($l['source'] !== 'expense') {
                $lignes[] = $l;

                continue;
            }

            $depense = $depenses->get($l['id']);

            if ($depense === null) {
                continue;
            }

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
                'property_name' => $ref['properties'][$depense->property_id] ?? null,
                'unit_id' => $depense->unit_id,
                'unit_reference' => $depense->unit_id === null ? null : ($lots[$depense->unit_id] ?? null),
                'mandant_id' => $depense->mandant_party_id,
                'mandant_name' => $nom($depense->mandant_party_id),
                'category_id' => $depense->category_term_id,
                'category' => $ref['categories'][$depense->category_term_id]->label(),
                'amount' => (int) $depense->total_gross->getAmount(),
                'outstanding' => null,
                'recoverable' => (int) $depense->recoverable_amount->getAmount(),
                'rubric' => $depense->recoverable_rubric,
                'state' => $this->selection->state($depense->status, $depense->settlement),
                'settlement' => $depense->settlement->value,
                'lock_version' => $depense->lock_version,
            ];
        }

        return $lignes;
    }
}
