<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Queries;

use App\Modules\Accounting\Data\AccountMovementData;
use App\Modules\Accounting\Data\AccountSummaryData;
use App\Modules\Accounting\Enums\Side;
use App\Modules\Accounting\Models\Account;
use App\Modules\Accounting\Models\JournalLine;
use App\Modules\Accounting\Support\MoneyColumns;
use Carbon\CarbonImmutable;
use Illuminate\Database\Query\JoinClause;
use Money\Money;

final class AccountOverview
{
    /**
     * @param  ?CarbonImmutable  $asOf  dernière date comptable incluse ; null = tout
     * @param  ?CarbonImmutable  $from  début de période ; ajoute les mouvements
     * @return list<AccountSummaryData>
     */
    public function all(?CarbonImmutable $asOf = null, ?CarbonImmutable $from = null): array
    {
        $requete = JournalLine::query()
            ->join('journal_entries as e', fn (JoinClause $j) => $j->on('e.id', '=', 'journal_lines.journal_entry_id')->on('e.organization_id', '=', 'journal_lines.organization_id'))
            ->when($asOf !== null, fn ($q) => $q->where('e.entry_date', '<', $asOf?->addDay()->format('Y-m-d')));
        $debut = $from?->format('Y-m-d') ?? '0000-00-00';

        $sommes = $requete->selectRaw(
            'journal_lines.account_id as account_id, journal_lines.currency as currency, sum(journal_lines.debit) as debit, sum(journal_lines.credit) as credit, '
            .'sum(case when e.entry_date < ? then journal_lines.debit else 0 end) as debit_avant, '
            .'sum(case when e.entry_date < ? then journal_lines.credit else 0 end) as credit_avant',
            [$debut, $debut],
        )
            ->groupBy('journal_lines.account_id', 'journal_lines.currency')
            ->orderBy('journal_lines.currency')
            ->toBase()->get()->groupBy('account_id');

        return array_values(Account::query()->orderBy('code')->get()->map(function (Account $compte) use ($sommes, $from): AccountSummaryData {
            $soldes = [];
            $mouvements = [];
            $solde = fn (Money $debit, Money $credit): Money => $compte->role->normalSide() === Side::Debit ? $debit->subtract($credit) : $credit->subtract($debit);

            foreach ($sommes->get($compte->id, []) as $somme) {
                $devise = MoneyColumns::currency($somme->currency);
                $debit = MoneyColumns::money($somme->debit, $devise);
                $credit = MoneyColumns::money($somme->credit, $devise);
                $soldes[] = $solde($debit, $credit);

                if ($from !== null) {
                    $debitAvant = MoneyColumns::money($somme->debit_avant, $devise);
                    $creditAvant = MoneyColumns::money($somme->credit_avant, $devise);
                    $mouvements[] = new AccountMovementData($solde($debitAvant, $creditAvant), $debit->subtract($debitAvant), $credit->subtract($creditAvant), $solde($debit, $credit));
                }
            }

            return new AccountSummaryData($compte->id, $compte->code, $compte->label, $compte->role, $soldes, $from === null ? null : $mouvements);
        })->all());
    }
}
