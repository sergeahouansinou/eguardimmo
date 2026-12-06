<?php

declare(strict_types=1);

namespace App\Modules\Rent\Queries;

use App\Modules\Rent\Models\Installment;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Query\Builder as QueryBuilder;

/**
 * Échéances reprises de l'ancienne application que seuls des paiements repris ont soldées (ADR 0009) : leur quittance
 * existe déjà hors de la plateforme et ne s'émet qu'à la demande. Un encaissement saisi depuis la reprise lève la règle.
 */
final class ImportedSettlements
{
    /**
     * @param  Builder<Installment>  $requete
     */
    public function only(Builder $requete): void
    {
        $requete
            ->whereExists(fn (QueryBuilder $q) => $q->from('legacy_mappings')
                ->where('legacy_mappings.target', 'installment')
                ->whereColumn('legacy_mappings.target_id', 'installments.id'))
            ->whereNotExists(fn (QueryBuilder $q) => $q->from('rent_payment_allocations')
                ->whereColumn('rent_payment_allocations.installment_id', 'installments.id')
                ->whereNull('rent_payment_allocations.reversed_at')
                ->whereNotExists(fn (QueryBuilder $p) => $p->from('legacy_mappings')
                    ->where('legacy_mappings.target', 'payment')
                    ->whereColumn('legacy_mappings.target_id', 'rent_payment_allocations.payment_id')));
    }

    /**
     * @param  Builder<Installment>  $requete
     */
    public function exclude(Builder $requete): void
    {
        $requete->whereNot(fn (Builder $q) => $this->only($q));
    }

    /**
     * @param  list<string>  $ids
     * @return list<string>
     */
    public function among(array $ids): array
    {
        if ($ids === []) {
            return [];
        }

        return array_values(Installment::query()->whereIn('id', $ids)->tap($this->only(...))->get(['id'])->map(fn (Installment $e): string => $e->id)->all());
    }
}
