<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Queries;

use App\Modules\Accounting\Data\AccountLedgerData;
use App\Modules\Accounting\Data\LedgerGroupData;
use App\Modules\Accounting\Data\LedgerLineData;
use App\Modules\Accounting\Enums\ErrorCode;
use App\Modules\Accounting\Enums\Journal;
use App\Modules\Accounting\Enums\Side;
use App\Modules\Accounting\Models\Account;
use App\Modules\Accounting\Models\JournalLine;
use App\Modules\Accounting\Models\LedgerMatch;
use App\Modules\Accounting\Support\MoneyColumns;
use App\Modules\Parties\PublicApi\PartyDirectory;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Query\JoinClause;
use Money\Currency;
use Money\Money;
use stdClass;

/**
 * Grand livre d'un compte : lignes par partie avec le solde au fil des écritures, ouverture et lettrage.
 */
final readonly class AccountLedger
{
    public const int LIGNES_MAX = 2000;

    public function __construct(private PartyDirectory $parties) {}

    /**
     * @param  ?int  $exportLimit  plafond de lignes d'un export ; dépassé, l'erreur est ExportTooLarge au lieu de StatementTooLong
     */
    public function of(string $accountId, Currency $currency, CarbonImmutable $from, CarbonImmutable $to, ?string $partyId, ?int $exportLimit = null): AccountLedgerData
    {
        $compte = Account::query()->find($accountId) ?? throw ErrorCode::AccountNotFound->problem();
        $cote = $compte->role->normalSide();
        $zero = new Money(0, $currency);

        $ouvertures = $this->ouvertures($compte, $currency, $from, $partyId);
        $lignes = $this->lignes($compte, $currency, $from, $to, $partyId, $exportLimit);

        $cles = array_map(strval(...), array_values(array_unique([...array_keys($lignes), ...array_keys($ouvertures)])));
        $noms = $this->noms(array_values(array_filter($cles, fn (string $cle): bool => $cle !== '')));

        $groupes = [];
        $totalOuverture = $totalDebit = $totalCredit = $totalCloture = $zero;

        foreach ($cles as $cle) {
            $ouverture = $ouvertures[$cle] ?? $zero;
            $courant = $ouverture;
            $debits = $credits = $zero;
            $detail = [];

            foreach ($lignes[$cle] ?? [] as $row) {
                $debit = MoneyColumns::money($row->debit, $currency);
                $credit = MoneyColumns::money($row->credit, $currency);
                $courant = $cote === Side::Debit ? $courant->add($debit)->subtract($credit) : $courant->add($credit)->subtract($debit);
                $debits = $debits->add($debit);
                $credits = $credits->add($credit);
                $detail[] = new LedgerLineData(
                    lineId: (string) $row->line_id,
                    entryId: (string) $row->entry_id,
                    reference: sprintf('%d-%06d', $row->fiscal_year, $row->number),
                    date: CarbonImmutable::parse(substr((string) $row->entry_date, 0, 10)),
                    journal: Journal::from((string) $row->journal),
                    label: (string) $row->label,
                    debit: $debit,
                    credit: $credit,
                    balance: $courant,
                    matchId: is_string($row->match_id) ? $row->match_id : null,
                    matchCode: is_numeric($row->match_sequence) ? LedgerMatch::codeOf((int) $row->match_sequence) : null,
                );
            }

            $groupes[] = new LedgerGroupData($cle === '' ? null : $cle, $cle === '' ? null : ($noms[$cle] ?? null), $ouverture, $detail, $debits, $credits, $courant);
            $totalOuverture = $totalOuverture->add($ouverture);
            $totalDebit = $totalDebit->add($debits);
            $totalCredit = $totalCredit->add($credits);
            $totalCloture = $totalCloture->add($courant);
        }

        usort($groupes, fn (LedgerGroupData $a, LedgerGroupData $b): int => strcmp((string) $a->partyName, (string) $b->partyName));

        return new AccountLedgerData($compte->id, $compte->code, $compte->label, $compte->role, $cote, $from, $to, $totalOuverture, $groupes, $totalDebit, $totalCredit, $totalCloture);
    }

    /**
     * @return array<string, Money> solde d'ouverture par partie ('' pour les lignes sans partie)
     */
    private function ouvertures(Account $compte, Currency $currency, CarbonImmutable $from, ?string $partyId): array
    {
        $cote = $compte->role->normalSide();
        $ouvertures = [];

        $rows = $this->base($compte, $currency, $partyId)
            ->where('e.entry_date', '<', $from->format('Y-m-d'))
            ->selectRaw('journal_lines.party_id as party_id, coalesce(sum(journal_lines.debit), 0) as debit, coalesce(sum(journal_lines.credit), 0) as credit')
            ->groupBy('journal_lines.party_id')
            ->toBase()->get();

        foreach ($rows as $row) {
            $debit = MoneyColumns::money($row->debit, $currency);
            $credit = MoneyColumns::money($row->credit, $currency);
            $solde = $cote === Side::Debit ? $debit->subtract($credit) : $credit->subtract($debit);

            if (! $solde->isZero()) {
                $ouvertures[(string) ($row->party_id ?? '')] = $solde;
            }
        }

        return $ouvertures;
    }

    /**
     * @return array<string, list<stdClass>> lignes de la période par partie
     */
    private function lignes(Account $compte, Currency $currency, CarbonImmutable $from, CarbonImmutable $to, ?string $partyId, ?int $exportLimit): array
    {
        $plafond = $exportLimit ?? self::LIGNES_MAX;
        $rows = $this->base($compte, $currency, $partyId)
            ->leftJoin('ledger_match_lines as ml', fn (JoinClause $j) => $j->on('ml.journal_line_id', '=', 'journal_lines.id')->on('ml.organization_id', '=', 'journal_lines.organization_id'))
            ->leftJoin('ledger_matches as m', fn (JoinClause $j) => $j->on('m.id', '=', 'ml.ledger_match_id')->on('m.organization_id', '=', 'ml.organization_id'))
            ->where('e.entry_date', '>=', $from->format('Y-m-d'))
            ->where('e.entry_date', '<', $to->addDay()->format('Y-m-d'))
            ->orderBy('e.entry_date')->orderBy('e.fiscal_year')->orderBy('e.number')->orderBy('journal_lines.position')
            ->select([
                'journal_lines.id as line_id', 'journal_lines.party_id', 'journal_lines.debit', 'journal_lines.credit',
                'e.id as entry_id', 'e.fiscal_year', 'e.number', 'e.entry_date', 'e.journal', 'e.label',
                'm.id as match_id', 'm.sequence as match_sequence',
            ])
            ->limit($plafond + 1)
            ->toBase()->get();

        if ($rows->count() > $plafond) {
            throw ($exportLimit === null ? ErrorCode::StatementTooLong : ErrorCode::ExportTooLarge)->problem();
        }

        $parPartie = [];

        foreach ($rows as $row) {
            $parPartie[(string) ($row->party_id ?? '')][] = $row;
        }

        return $parPartie;
    }

    /**
     * @param  list<string>  $partyIds
     * @return array<string, string>
     */
    private function noms(array $partyIds): array
    {
        if ($partyIds === []) {
            return [];
        }

        return array_map(fn ($partie): string => $partie->displayName, $this->parties->findMany($partyIds));
    }

    /**
     * @return Builder<JournalLine>
     */
    private function base(Account $compte, Currency $currency, ?string $partyId): Builder
    {
        return JournalLine::query()
            ->join('journal_entries as e', fn (JoinClause $j) => $j->on('e.id', '=', 'journal_lines.journal_entry_id')->on('e.organization_id', '=', 'journal_lines.organization_id'))
            ->where('journal_lines.account_id', $compte->id)
            ->where('journal_lines.currency', $currency->getCode())
            ->when($partyId !== null, fn (Builder $q): Builder => $q->where('journal_lines.party_id', $partyId));
    }
}
