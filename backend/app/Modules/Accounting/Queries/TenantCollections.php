<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Queries;

use App\Modules\Accounting\Data\TenantCollectionData;
use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\Enums\SourceType;
use App\Modules\Accounting\Models\JournalLine;
use App\Modules\Accounting\Support\MoneyColumns;
use Carbon\CarbonImmutable;
use Illuminate\Database\Query\JoinClause;
use Money\Currency;

final class TenantCollections
{
    /**
     * @return list<TenantCollectionData>
     */
    public function between(Currency $currency, CarbonImmutable $from, CarbonImmutable $to): array
    {
        $lues = JournalLine::query()
            ->join('journal_entries as e', fn (JoinClause $j) => $j->on('e.id', '=', 'journal_lines.journal_entry_id')->on('e.organization_id', '=', 'journal_lines.organization_id'))
            ->join('accounts as a', fn (JoinClause $j) => $j->on('a.id', '=', 'journal_lines.account_id')->on('a.organization_id', '=', 'journal_lines.organization_id'))
            ->leftJoin('journal_entries as o', fn (JoinClause $j) => $j->on('o.id', '=', 'e.reversal_of_id')->on('o.organization_id', '=', 'e.organization_id'))
            ->where('journal_lines.currency', $currency->getCode())
            ->where('a.role', AccountRole::TenantReceivable->value)
            ->whereNotNull('journal_lines.lease_id')
            ->whereRaw('coalesce(o.source_type, e.source_type) = ?', [SourceType::Payment->value])
            ->where('e.entry_date', '>=', $from->format('Y-m-d'))
            ->where('e.entry_date', '<', $to->addDay()->format('Y-m-d'))
            ->selectRaw('journal_lines.lease_id as lease_id, journal_lines.unit_id as unit_id, substr(e.entry_date, 1, 7) as month, sum(journal_lines.debit) as debit, sum(journal_lines.credit) as credit')
            ->groupBy('journal_lines.lease_id', 'journal_lines.unit_id')
            ->groupByRaw('substr(e.entry_date, 1, 7)')
            ->toBase()->get();

        $encaissements = [];

        foreach ($lues as $ligne) {
            $encaissements[] = new TenantCollectionData(
                (string) $ligne->lease_id,
                is_string($ligne->unit_id) ? $ligne->unit_id : null,
                (string) $ligne->month,
                MoneyColumns::money($ligne->credit, $currency)->subtract(MoneyColumns::money($ligne->debit, $currency)),
            );
        }

        return $encaissements;
    }
}
