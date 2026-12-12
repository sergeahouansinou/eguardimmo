<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Queries;

use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\Enums\SourceType;
use App\Modules\Accounting\Models\JournalLine;
use Carbon\CarbonImmutable;
use Illuminate\Database\Query\Builder;
use Illuminate\Database\Query\JoinClause;
use Money\Currency;

final class LastPayments
{
    /**
     * @param  list<string>  $leaseIds
     * @return array<string, string> date comptable Y-m-d par identifiant de bail
     */
    public function of(array $leaseIds, Currency $currency, CarbonImmutable $asOf): array
    {
        if ($leaseIds === []) {
            return [];
        }

        $lignes = JournalLine::query()
            ->join('journal_entries as e', fn (JoinClause $j) => $j->on('e.id', '=', 'journal_lines.journal_entry_id')->on('e.organization_id', '=', 'journal_lines.organization_id'))
            ->join('accounts as a', fn (JoinClause $j) => $j->on('a.id', '=', 'journal_lines.account_id')->on('a.organization_id', '=', 'journal_lines.organization_id'))
            ->where('a.role', AccountRole::TenantReceivable->value)
            ->where('e.source_type', SourceType::Payment->value)
            ->whereNotExists(fn (Builder $q) => $q->from('journal_entries as r')->whereColumn('r.reversal_of_id', 'e.id')->whereColumn('r.organization_id', 'e.organization_id'))
            ->where('journal_lines.credit', '>', 0)
            ->where('journal_lines.currency', $currency->getCode())
            ->where('e.entry_date', '<', $asOf->addDay()->format('Y-m-d'))
            ->whereIn('journal_lines.lease_id', $leaseIds)
            ->groupBy('journal_lines.lease_id')
            ->selectRaw('journal_lines.lease_id as lease_id, max(e.entry_date) as paid_on')
            ->toBase()
            ->get();

        $dates = [];

        foreach ($lignes as $ligne) {
            $dates[(string) $ligne->lease_id] = substr((string) $ligne->paid_on, 0, 10);
        }

        return $dates;
    }
}
