<?php

declare(strict_types=1);

namespace App\Modules\Charges\Queries;

use App\Modules\Charges\Models\Expense;
use App\Shared\Http\ListWindow;
use Illuminate\Database\Eloquent\Builder;

/**
 * Page, nombre et total des lignes retenues.
 *
 * @phpstan-import-type References from ExpenseLines
 */
final readonly class ExpenseWindow
{
    public function __construct(
        private ExpenseSelection $selection,
        private ExpenseLines $lignes,
    ) {}

    /**
     * @param  array{tab: string, q: string|null, in: string, from: string|null, to: string|null, category: string|null, property: string|null, mandant: string|null, supplier: string|null, settlement: string|null, sort: string, direction: string|null, page: int, per_page: int}  $f
     * @param  References  $ref
     * @param  list<array<string, mixed>>  $factures
     * @return array{rows: list<array<string, mixed>>, total: int, amount: int}
     */
    public function window(array $f, string $devise, array $ref, array $factures): array
    {
        $descendant = $f['direction'] === null ? $f['sort'] !== 'supplier' : $f['direction'] === 'desc';
        $cle = match ($f['sort']) {
            'supplier' => 'supplier_name',
            'amount' => 'amount',
            default => 'date',
        };
        $factures = array_values(array_filter($factures, fn (array $l): bool => $this->selection->keepsBill($l, $f)));
        $requete = $this->selection->filtered($f, $devise);

        if ($f['q'] === null && $f['sort'] !== 'supplier') {
            $sommes = (clone $requete)->selectRaw('count(*) as nombre, sum(total_gross) as montant')->toBase()->first();
            $total = (int) ($sommes->nombre ?? 0);
            $montant = (int) ($sommes->montant ?? 0);
            // La page fusionnée ne peut contenir que les premières dépenses dans l'ordre demandé.
            $depenses = $requete
                ->orderBy($f['sort'] === 'amount' ? 'total_gross' : 'document_on', $descendant ? 'desc' : 'asc')
                ->orderByDesc('id')
                ->limit($f['page'] * $f['per_page'])
                ->toBase()->get(['id', 'document_on', 'total_gross'])
                ->map(fn (object $e): array => ['source' => 'expense', 'id' => (string) $e->id, 'date' => substr((string) $e->document_on, 0, 10), 'amount' => (int) $e->total_gross])
                ->all();
        } else {
            $depenses = $this->searched($requete, $f, $ref);
            $total = count($depenses);
            $montant = (int) array_sum(array_column($depenses, 'amount'));
        }

        $retenues = [...$depenses, ...$factures];
        usort($retenues, fn (array $a, array $b): int => ListWindow::compare($a[$cle], $b[$cle], $descendant) ?: strcmp($b['id'], $a['id']));

        return [
            'rows' => $this->lignes->hydrate(array_slice($retenues, ($f['page'] - 1) * $f['per_page'], $f['per_page']), $ref),
            'total' => $total + count($factures),
            'amount' => $montant + (int) array_sum(array_column($factures, 'amount')),
        ];
    }

    /**
     * Recherche texte et tri par fournisseur : colonnes utiles seulement, sur les dépenses déjà filtrées en SQL.
     *
     * @param  Builder<Expense>  $requete
     * @param  array<string, mixed>  $f
     * @param  References  $ref
     * @return list<array<string, mixed>>
     */
    private function searched(Builder $requete, array $f, array $ref): array
    {
        $candidates = $requete->toBase()->get(['id', 'document_on', 'total_gross', 'payee_party_id', 'payee_label', 'property_id', 'unit_id', 'category_term_id', 'reference']);
        $lots = $f['q'] !== null && in_array($f['in'], ['all', 'property'], true)
            ? $this->lignes->unitReferences(array_values($candidates->pluck('unit_id')->all()))
            : [];
        $retenues = [];

        foreach ($candidates as $e) {
            $ligne = [
                'source' => 'expense',
                'id' => (string) $e->id,
                'date' => substr((string) $e->document_on, 0, 10),
                'amount' => (int) $e->total_gross,
                'supplier_name' => ($e->payee_party_id === null ? null : ($ref['parties'][$e->payee_party_id] ?? null)?->displayName) ?? $e->payee_label,
                'property_name' => $ref['properties'][$e->property_id] ?? null,
                'unit_reference' => $e->unit_id === null ? null : ($lots[$e->unit_id] ?? null),
                'category' => $ref['categories'][$e->category_term_id]->label(),
                'reference' => $e->reference,
            ];

            if ($this->selection->matches($ligne, $f)) {
                $retenues[] = $ligne;
            }
        }

        return $retenues;
    }
}
