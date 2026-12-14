<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Queries;

use App\Modules\Accounting\Data\LineFilters;
use App\Modules\Accounting\Data\LinePageData;
use App\Modules\Accounting\Data\LineRowData;
use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\Enums\ErrorCode;
use App\Modules\Accounting\Enums\Journal;
use App\Modules\Accounting\Enums\LineOrder;
use App\Modules\Accounting\Models\Account;
use App\Modules\Accounting\Models\LedgerMatch;
use App\Modules\Accounting\Support\LineFiltering;
use App\Modules\Accounting\Support\MoneyColumns;
use App\Modules\Parties\PublicApi\PartyDirectory;
use Illuminate\Database\Query\JoinClause;
use Money\Currency;
use stdClass;

/**
 * Lignes d'écriture filtrées, triées et paginées en base : journal, grand livre d'un compte ou compte d'un bail.
 */
final readonly class JournalLines
{
    public function __construct(
        private LineFiltering $filtrage,
        private LineBalances $soldes,
        private PartyDirectory $parties,
    ) {}

    public function page(LineFilters $filtres): LinePageData
    {
        $compte = $filtres->accountId === null ? null : (Account::query()->find($filtres->accountId) ?? throw ErrorCode::AccountNotFound->problem());
        $devise = new Currency($filtres->currency);
        $sansJournal = $this->filtrage->apply($filtres, $compte);

        $journaux = array_fill_keys(array_map(fn (Journal $journal): string => $journal->value, Journal::cases()), 0);

        foreach ((clone $sansJournal)->selectRaw('e.journal as journal, count(*) as n')->groupBy('e.journal')->toBase()->get() as $ligne) {
            $journaux[(string) $ligne->journal] = (int) $ligne->n;
        }

        $requete = $filtres->journals === [] ? $sansJournal : $sansJournal->whereIn('e.journal', array_map(fn (Journal $journal): string => $journal->value, $filtres->journals));
        $sommes = (clone $requete)->selectRaw('count(*) as n, coalesce(sum(journal_lines.debit), 0) as debit, coalesce(sum(journal_lines.credit), 0) as credit')->toBase()->first();

        $page = (clone $requete)
            ->join('accounts as a', fn (JoinClause $j) => $j->on('a.id', '=', 'journal_lines.account_id')->on('a.organization_id', '=', 'journal_lines.organization_id'))
            ->leftJoin('ledger_match_lines as ml', fn (JoinClause $j) => $j->on('ml.journal_line_id', '=', 'journal_lines.id')->on('ml.organization_id', '=', 'journal_lines.organization_id'))
            ->leftJoin('ledger_matches as m', fn (JoinClause $j) => $j->on('m.id', '=', 'ml.ledger_match_id')->on('m.organization_id', '=', 'ml.organization_id'));

        if ($filtres->order === LineOrder::Date) {
            $page->orderByDesc('e.entry_date')->orderByDesc('e.fiscal_year')->orderByDesc('e.number')->orderBy('journal_lines.position');
        } else {
            if ($filtres->order === LineOrder::Party) {
                $page->orderByRaw('case when journal_lines.party_id is null then 1 else 0 end')->orderBy('journal_lines.party_id');
            }

            $page->orderBy('e.entry_date')->orderBy('e.fiscal_year')->orderBy('e.number')->orderBy('journal_lines.position');
        }

        $lignes = array_values($page->select([
            'journal_lines.id as line_id', 'journal_lines.position', 'journal_lines.party_id', 'journal_lines.lease_id', 'journal_lines.unit_id',
            'journal_lines.debit', 'journal_lines.credit', 'e.id as entry_id', 'e.fiscal_year', 'e.number', 'e.entry_date', 'e.journal', 'e.label', 'e.reversal_of_id',
            'a.id as account_id', 'a.code as account_code', 'a.label as account_label', 'a.role as account_role', 'm.id as match_id', 'm.sequence as match_sequence',
        ])->forPage($filtres->page, $filtres->perPage)->toBase()->get()->all());

        $noms = $this->noms($lignes);
        $soldes = $compte === null || $filtres->order === LineOrder::Date ? [] : $this->soldes->running($filtres, $compte, $lignes);
        $groupes = $compte === null || $filtres->order !== LineOrder::Party ? [] : $this->soldes->groups($filtres, $compte, $requete, $lignes, $noms);

        return new LinePageData(
            array_map(fn (stdClass $ligne): LineRowData => new LineRowData(
                id: (string) $ligne->line_id,
                entryId: (string) $ligne->entry_id,
                reference: sprintf('%d-%06d', $ligne->fiscal_year, $ligne->number),
                position: (int) $ligne->position,
                date: substr((string) $ligne->entry_date, 0, 10),
                journal: Journal::from((string) $ligne->journal),
                label: (string) $ligne->label,
                accountId: (string) $ligne->account_id,
                accountCode: (string) $ligne->account_code,
                accountLabel: (string) $ligne->account_label,
                accountRole: AccountRole::from((string) $ligne->account_role),
                partyId: is_string($ligne->party_id) ? $ligne->party_id : null,
                partyName: is_string($ligne->party_id) ? ($noms[$ligne->party_id] ?? null) : null,
                leaseId: is_string($ligne->lease_id) ? $ligne->lease_id : null,
                unitId: is_string($ligne->unit_id) ? $ligne->unit_id : null,
                debit: MoneyColumns::money($ligne->debit, $devise),
                credit: MoneyColumns::money($ligne->credit, $devise),
                balance: $soldes[(string) $ligne->line_id] ?? null,
                matchId: is_string($ligne->match_id) ? $ligne->match_id : null,
                matchCode: is_numeric($ligne->match_sequence) ? LedgerMatch::codeOf((int) $ligne->match_sequence) : null,
                isReversal: is_string($ligne->reversal_of_id),
            ), $lignes),
            $groupes,
            (int) ($sommes->n ?? 0),
            MoneyColumns::money($sommes->debit ?? 0, $devise),
            MoneyColumns::money($sommes->credit ?? 0, $devise),
            $journaux,
            $filtres->page,
            $filtres->perPage,
        );
    }

    /**
     * @param  list<stdClass>  $lignes
     * @return array<string, string>
     */
    private function noms(array $lignes): array
    {
        $ids = array_values(array_unique(array_filter(array_map(fn (stdClass $ligne): ?string => is_string($ligne->party_id) ? $ligne->party_id : null, $lignes))));

        return $ids === [] ? [] : array_map(fn ($partie): string => $partie->displayName, $this->parties->findMany($ids));
    }
}
