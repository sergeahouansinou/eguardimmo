<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Support;

use App\Modules\Accounting\Data\LineFilters;
use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\Enums\Lettering;
use App\Modules\Accounting\Enums\LineSearchField;
use App\Modules\Accounting\Models\Account;
use App\Modules\Accounting\Models\JournalLine;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Shared\Database\LikePattern;
use App\Shared\Money\SearchAmount;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Query\Builder as QueryBuilder;
use Illuminate\Database\Query\JoinClause;

final readonly class LineFiltering
{
    public function __construct(private PartyDirectory $parties) {}

    /**
     * Lignes de l'organisation courante dans une devise, jointes à leur écriture (`e`).
     *
     * @param  non-empty-string  $currency
     * @return Builder<JournalLine>
     */
    public function base(string $currency): Builder
    {
        return JournalLine::query()
            ->join('journal_entries as e', fn (JoinClause $j) => $j->on('e.id', '=', 'journal_lines.journal_entry_id')->on('e.organization_id', '=', 'journal_lines.organization_id'))
            ->where('journal_lines.currency', $currency);
    }

    /**
     * Tous les filtres sauf le journal (compté à part).
     *
     * @return Builder<JournalLine>
     */
    public function apply(LineFilters $filtres, ?Account $compte): Builder
    {
        $requete = $this->base($filtres->currency);

        foreach (['journal_lines.account_id' => $compte?->id, 'journal_lines.party_id' => $filtres->partyId, 'journal_lines.lease_id' => $filtres->leaseId] as $colonne => $valeur) {
            if ($valeur !== null) {
                $requete->where($colonne, $valeur);
            }
        }

        if ($filtres->from !== null) {
            $requete->where('e.entry_date', '>=', $filtres->from->format('Y-m-d'));
        }

        if ($filtres->to !== null) {
            $requete->where('e.entry_date', '<', $filtres->to->addDay()->format('Y-m-d'));
        }

        if ($filtres->side !== null) {
            $requete->where('journal_lines.'.$filtres->side->value, '>', 0);
        }

        if ($filtres->amountMin !== null) {
            $requete->where(fn (Builder $q) => $q->where('journal_lines.debit', '>=', $filtres->amountMin)->orWhere('journal_lines.credit', '>=', $filtres->amountMin));
        }

        if ($filtres->amountMax !== null) {
            $requete->where('journal_lines.debit', '<=', $filtres->amountMax)->where('journal_lines.credit', '<=', $filtres->amountMax);
        }

        if ($filtres->lettering !== Lettering::All) {
            $lettree = fn (QueryBuilder $q) => $q->from('ledger_match_lines as lettrage')
                ->whereColumn('lettrage.journal_line_id', 'journal_lines.id')->whereColumn('lettrage.organization_id', 'journal_lines.organization_id');
            $filtres->lettering === Lettering::Matched ? $requete->whereExists($lettree) : $requete->whereNotExists($lettree);
        }

        if ($filtres->thirdPartyOnly) {
            $requete->whereIn('journal_lines.account_id', Account::query()->whereIn('role', array_map(fn (AccountRole $role): string => $role->value, AccountRole::thirdParty()))->select('id'));
        }

        if ($filtres->debtorsOnly && $compte !== null) {
            $debiteurs = $this->base($filtres->currency)->where('journal_lines.account_id', $compte->id)->whereNotNull('journal_lines.party_id')
                ->when($filtres->to !== null, fn (Builder $q): Builder => $q->where('e.entry_date', '<', $filtres->to?->addDay()->format('Y-m-d')))
                ->groupBy('journal_lines.party_id')
                ->havingRaw('sum(journal_lines.debit) > sum(journal_lines.credit)')
                ->select('journal_lines.party_id');
            $requete->whereIn('journal_lines.party_id', $debiteurs->toBase());
        }

        if ($filtres->search !== null) {
            $this->search($requete, $filtres, $filtres->search);
        }

        return $requete;
    }

    /**
     * @param  Builder<JournalLine>  $requete
     */
    private function search(Builder $requete, LineFilters $filtres, string $terme): void
    {
        $champ = $filtres->searchField;
        $dans = fn (LineSearchField $attendu): bool => $champ === LineSearchField::All || $champ === $attendu;
        $motif = LikePattern::contains($terme);
        $comptes = $dans(LineSearchField::Account)
            ? Account::query()->where(fn (Builder $q) => $q->whereRaw("LOWER(code) LIKE ? ESCAPE '!'", [$motif])->orWhereRaw("LOWER(label) LIKE ? ESCAPE '!'", [$motif]))->pluck('id')->all()
            : [];
        $tiers = $dans(LineSearchField::Party) ? $this->parties->idsMatching($terme) : [];
        $montant = $dans(LineSearchField::Amount) ? SearchAmount::minor($terme, $filtres->currency) : null;
        $piece = $dans(LineSearchField::Reference) && preg_match('/^(?:(\d{4})-)?(\d{1,9})$/D', trim($terme), $m) === 1 ? $m : null;

        $requete->where(function (Builder $q) use ($dans, $motif, $comptes, $tiers, $montant, $piece): void {
            $q->whereRaw('1 = 0');

            if ($dans(LineSearchField::Label)) {
                $q->orWhereRaw("LOWER(e.label) LIKE ? ESCAPE '!'", [$motif]);
            }

            if ($comptes !== []) {
                $q->orWhereIn('journal_lines.account_id', $comptes);
            }

            if ($tiers !== []) {
                $q->orWhereIn('journal_lines.party_id', $tiers);
            }

            if ($montant !== null && $montant > 0) {
                $q->orWhere('journal_lines.debit', $montant)->orWhere('journal_lines.credit', $montant);
            }

            if ($piece !== null) {
                $q->orWhere(fn (Builder $p) => $p->where('e.number', (int) $piece[2])->when($piece[1] !== '', fn (Builder $a) => $a->where('e.fiscal_year', (int) $piece[1])));
            }
        });
    }
}
