<?php

declare(strict_types=1);

namespace App\Modules\Charges\Queries;

use App\Modules\Charges\Enums\ExpenseSettlement;
use App\Modules\Charges\Enums\ExpenseStatus;
use App\Modules\Charges\Models\Expense;
use App\Shared\Http\ListWindow;
use Illuminate\Database\Eloquent\Builder;

/**
 * Quelles dépenses et factures fournisseurs la liste retient : état, onglet, filtres et recherche.
 */
final readonly class ExpenseSelection
{
    /**
     * @return Builder<Expense>
     */
    public function base(string $devise): Builder
    {
        return Expense::query()->where('currency', $devise)->where('status', '!=', ExpenseStatus::Cancelled->value);
    }

    public function state(ExpenseStatus $statut, ExpenseSettlement $reglement): string
    {
        return match (true) {
            $statut === ExpenseStatus::PendingApproval => 'to_approve',
            $reglement === ExpenseSettlement::None => 'recorded',
            default => 'paid',
        };
    }

    /**
     * Traduction SQL de `state()` pour un onglet ; aucune dépense n'est « à payer ».
     *
     * @param  Builder<Expense>  $q
     */
    private function inTab(Builder $q, string $onglet): void
    {
        match ($onglet) {
            'to_approve' => $q->where('status', ExpenseStatus::PendingApproval->value),
            'paid' => $q->where('status', '!=', ExpenseStatus::PendingApproval->value)->where('settlement', '!=', ExpenseSettlement::None->value),
            default => $q->whereRaw('1 = 0'),
        };
    }

    /**
     * @param  array{tab: string, q: string|null, in: string, from: string|null, to: string|null, category: string|null, property: string|null, mandant: string|null, supplier: string|null, settlement: string|null, sort: string, direction: string|null, page: int, per_page: int}  $f
     * @return Builder<Expense>
     */
    public function filtered(array $f, string $devise): Builder
    {
        return $this->base($devise)
            ->when($f['tab'] !== 'all', fn (Builder $q) => $this->inTab($q, $f['tab']))
            ->when($f['from'] !== null, fn (Builder $q) => $q->where('document_on', '>=', $f['from']))
            ->when($f['to'] !== null, fn (Builder $q) => $q->where('document_on', '<', ListWindow::dayAfter((string) $f['to'])))
            ->when($f['category'] !== null, fn (Builder $q) => $q->where('category_term_id', $f['category']))
            ->when($f['property'] !== null, fn (Builder $q) => $q->where('property_id', $f['property']))
            ->when($f['mandant'] !== null, fn (Builder $q) => $q->where('mandant_party_id', $f['mandant']))
            ->when($f['supplier'] !== null, fn (Builder $q) => $q->where('payee_party_id', $f['supplier']))
            ->when($f['settlement'] !== null, fn (Builder $q) => $q->where('settlement', $f['settlement']));
    }

    /**
     * @param  array<string, mixed>  $l
     * @param  array<string, mixed>  $f
     */
    public function keepsBill(array $l, array $f): bool
    {
        return ($f['tab'] === 'all' || $l['state'] === $f['tab'])
            && ($f['from'] === null || $l['date'] >= $f['from'])
            && ($f['to'] === null || $l['date'] <= $f['to'])
            && ($f['category'] === null || $l['category_id'] === $f['category'])
            && ($f['property'] === null || $l['property_id'] === $f['property'])
            && ($f['mandant'] === null || $l['mandant_id'] === $f['mandant'])
            && ($f['supplier'] === null || $l['supplier_id'] === $f['supplier'])
            && $f['settlement'] === null
            && $this->matches($l, $f);
    }

    /**
     * @param  array<string, mixed>  $l
     * @param  array<string, mixed>  $f
     */
    public function matches(array $l, array $f): bool
    {
        return ListWindow::found(match ($f['in']) {
            'supplier' => [$l['supplier_name']],
            'property' => [$l['property_name'], $l['unit_reference']],
            'category' => [$l['category']],
            default => [$l['supplier_name'], $l['property_name'], $l['unit_reference'], $l['category'], $l['reference']],
        }, $f['q']);
    }
}
