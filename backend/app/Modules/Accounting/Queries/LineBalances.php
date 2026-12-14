<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Queries;

use App\Modules\Accounting\Data\LineFilters;
use App\Modules\Accounting\Data\LineGroupData;
use App\Modules\Accounting\Enums\LineOrder;
use App\Modules\Accounting\Enums\Side;
use App\Modules\Accounting\Models\Account;
use App\Modules\Accounting\Models\JournalLine;
use App\Modules\Accounting\Support\LineFiltering;
use App\Modules\Accounting\Support\MoneyColumns;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Facades\DB;
use Money\Currency;
use Money\Money;
use stdClass;

/**
 * Soldes d'un grand livre : toujours calculés sur toutes les lignes du compte, quels que soient les filtres d'affichage.
 */
final readonly class LineBalances
{
    public function __construct(private LineFiltering $filtrage) {}

    /**
     * @param  list<stdClass>  $lignes
     * @return array<string, Money> solde après chaque ligne de la page
     */
    public function running(LineFilters $filtres, Account $compte, array $lignes): array
    {
        if ($lignes === []) {
            return [];
        }

        $devise = new Currency($filtres->currency);
        $toutes = $this->jusquALaFin($filtres, $compte);
        $partition = '';

        if ($filtres->order === LineOrder::Party) {
            $this->pourLesTiers($toutes, $lignes);
            $partition = 'partition by journal_lines.party_id ';
        }

        $fenetre = "over ({$partition}order by e.entry_date, e.fiscal_year, e.number, journal_lines.position rows between unbounded preceding and current row)";
        // Deux cumuls séparés : débit - crédit ligne à ligne déborde sur les colonnes non signées de MySQL.
        $toutes->selectRaw("journal_lines.id as line_id, sum(journal_lines.debit) {$fenetre} as debit, sum(journal_lines.credit) {$fenetre} as credit");

        $soldes = [];
        $ids = array_map(fn (stdClass $ligne): string => (string) $ligne->line_id, $lignes);

        foreach (DB::query()->fromSub($toutes->toBase(), 's')->whereIn('line_id', $ids)->get() as $ligne) {
            $soldes[(string) $ligne->line_id] = $this->solde($compte, $ligne->debit, $ligne->credit, $devise);
        }

        return $soldes;
    }

    /**
     * @param  Builder<JournalLine>  $filtrees
     * @param  list<stdClass>  $lignes
     * @param  array<string, string>  $noms
     * @return list<LineGroupData>
     */
    public function groups(LineFilters $filtres, Account $compte, Builder $filtrees, array $lignes, array $noms): array
    {
        if ($lignes === []) {
            return [];
        }

        $devise = new Currency($filtres->currency);
        $filtrees = clone $filtrees;
        $this->pourLesTiers($filtrees, $lignes);
        $affichees = [];

        foreach ($filtrees->selectRaw('journal_lines.party_id as party_id, count(*) as n, sum(journal_lines.debit) as debit, sum(journal_lines.credit) as credit')->groupBy('journal_lines.party_id')->toBase()->get() as $somme) {
            $affichees[(string) ($somme->party_id ?? '')] = $somme;
        }

        $toutes = $this->jusquALaFin($filtres, $compte);
        $this->pourLesTiers($toutes, $lignes);
        $avant = $filtres->from?->format('Y-m-d') ?? '0000-00-00';
        $soldes = [];

        foreach ($toutes->selectRaw(
            'journal_lines.party_id as party_id, coalesce(sum(journal_lines.debit), 0) as debit, coalesce(sum(journal_lines.credit), 0) as credit, '
            .'coalesce(sum(case when e.entry_date < ? then journal_lines.debit else 0 end), 0) as debit_avant, '
            .'coalesce(sum(case when e.entry_date < ? then journal_lines.credit else 0 end), 0) as credit_avant',
            [$avant, $avant],
        )->groupBy('journal_lines.party_id')->toBase()->get() as $somme) {
            $soldes[(string) ($somme->party_id ?? '')] = $somme;
        }

        $references = [];
        $sources = $this->jusquALaFin($filtres, $compte);
        $this->pourLesTiers($sources, $lignes);

        foreach ($sources->select(['journal_lines.party_id', 'journal_lines.lease_id', 'journal_lines.unit_id'])->distinct()->toBase()->get() as $lien) {
            $cle = (string) ($lien->party_id ?? '');

            if (is_string($lien->lease_id)) {
                $references[$cle]['lease'][$lien->lease_id] = true;
            }

            if (is_string($lien->unit_id)) {
                $references[$cle]['unit'][$lien->unit_id] = true;
            }
        }

        $groupes = [];

        foreach (array_values(array_unique(array_map(fn (stdClass $ligne): string => (string) ($ligne->party_id ?? ''), $lignes))) as $cle) {
            $groupes[] = new LineGroupData(
                partyId: $cle === '' ? null : $cle,
                partyName: $noms[$cle] ?? null,
                lines: (int) ($affichees[$cle]->n ?? 0),
                debit: MoneyColumns::money($affichees[$cle]->debit ?? 0, $devise),
                credit: MoneyColumns::money($affichees[$cle]->credit ?? 0, $devise),
                opening: $this->solde($compte, $soldes[$cle]->debit_avant ?? 0, $soldes[$cle]->credit_avant ?? 0, $devise),
                closing: $this->solde($compte, $soldes[$cle]->debit ?? 0, $soldes[$cle]->credit ?? 0, $devise),
                leaseIds: array_keys($references[$cle]['lease'] ?? []),
                unitIds: array_keys($references[$cle]['unit'] ?? []),
            );
        }

        return $groupes;
    }

    /**
     * @return Builder<JournalLine>
     */
    private function jusquALaFin(LineFilters $filtres, Account $compte): Builder
    {
        $requete = $this->filtrage->base($filtres->currency)->where('journal_lines.account_id', $compte->id);

        if ($filtres->to !== null) {
            $requete->where('e.entry_date', '<', $filtres->to->addDay()->format('Y-m-d'));
        }

        if ($filtres->leaseId !== null) {
            $requete->where('journal_lines.lease_id', $filtres->leaseId);
        }

        if ($filtres->partyId !== null) {
            $requete->where('journal_lines.party_id', $filtres->partyId);
        }

        return $requete;
    }

    /**
     * @param  Builder<JournalLine>  $requete
     * @param  list<stdClass>  $lignes
     */
    private function pourLesTiers(Builder $requete, array $lignes): void
    {
        $ids = array_values(array_unique(array_filter(array_map(fn (stdClass $ligne): ?string => is_string($ligne->party_id) ? $ligne->party_id : null, $lignes))));
        $sansTiers = array_any($lignes, fn (stdClass $ligne): bool => $ligne->party_id === null);

        $requete->where(function (Builder $q) use ($ids, $sansTiers): void {
            $q->whereIn('journal_lines.party_id', $ids);

            if ($sansTiers) {
                $q->orWhereNull('journal_lines.party_id');
            }
        });
    }

    private function solde(Account $compte, mixed $debit, mixed $credit, Currency $devise): Money
    {
        $debit = MoneyColumns::money($debit, $devise);
        $credit = MoneyColumns::money($credit, $devise);

        return $compte->role->normalSide() === Side::Debit ? $debit->subtract($credit) : $credit->subtract($debit);
    }
}
