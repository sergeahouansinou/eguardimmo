<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Queries;

use App\Modules\Accounting\Data\LedgerSummaryData;
use App\Modules\Accounting\Data\LineFilters;
use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\Enums\Lettering;
use App\Modules\Accounting\Models\Account;
use App\Modules\Accounting\Models\JournalLine;
use App\Modules\Accounting\Support\LineFiltering;
use App\Modules\Accounting\Support\MoneyColumns;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Facades\DB;
use Money\Currency;
use Money\Money;

final readonly class LedgerSummary
{
    public function __construct(private LineFiltering $filtrage) {}

    /**
     * @param  non-empty-string  $currency
     */
    public function of(string $currency, CarbonImmutable $asOf): LedgerSummaryData
    {
        $devise = new Currency($currency);
        $soldes = [];

        foreach ($this->jusqua($currency, $asOf)
            ->join('accounts as a', fn ($j) => $j->on('a.id', '=', 'journal_lines.account_id')->on('a.organization_id', '=', 'journal_lines.organization_id'))
            ->whereIn('a.role', [AccountRole::OwnerPayable->value, AccountRole::TrustBank->value, AccountRole::Bank->value])
            ->selectRaw('a.role as role, sum(journal_lines.debit) as debit, sum(journal_lines.credit) as credit')
            ->groupBy('a.role')->toBase()->get() as $somme) {
            $solde = MoneyColumns::money($somme->debit, $devise)->subtract(MoneyColumns::money($somme->credit, $devise));
            $soldes[(string) $somme->role] = AccountRole::from((string) $somme->role) === AccountRole::OwnerPayable ? $solde->negative() : $solde;
        }

        $debiteurs = $this->jusqua($currency, $asOf)
            ->whereIn('journal_lines.account_id', Account::query()->where('role', AccountRole::TenantReceivable->value)->select('id'))
            ->whereNotNull('journal_lines.party_id')
            ->groupBy('journal_lines.party_id')
            ->havingRaw('sum(journal_lines.debit) > sum(journal_lines.credit)')
            ->selectRaw('sum(journal_lines.debit) as debit, sum(journal_lines.credit) as credit');
        $dettes = DB::query()->fromSub($debiteurs->toBase(), 's')->selectRaw('count(*) as n, coalesce(sum(debit), 0) as debit, coalesce(sum(credit), 0) as credit')->first();

        $ouvertes = $this->filtrage->apply(new LineFilters(currency: $currency, to: $asOf, lettering: Lettering::Open, thirdPartyOnly: true), null)
            ->selectRaw('count(*) as n, min(e.entry_date) as depuis')->toBase()->first();
        $zero = new Money(0, $devise);
        $depuis = $ouvertes->depuis ?? null;

        return new LedgerSummaryData(
            asOf: $asOf->format('Y-m-d'),
            tenantDebts: MoneyColumns::money($dettes->debit ?? 0, $devise)->subtract(MoneyColumns::money($dettes->credit ?? 0, $devise)),
            debtorAccounts: (int) ($dettes->n ?? 0),
            ownerPayable: $soldes[AccountRole::OwnerPayable->value] ?? $zero,
            trustBank: $soldes[AccountRole::TrustBank->value] ?? $zero,
            bank: $soldes[AccountRole::Bank->value] ?? $zero,
            unmatchedCount: (int) ($ouvertes->n ?? 0),
            unmatchedSince: is_string($depuis) ? substr($depuis, 0, 10) : null,
        );
    }

    /**
     * @param  non-empty-string  $currency
     * @return Builder<JournalLine>
     */
    private function jusqua(string $currency, CarbonImmutable $asOf): Builder
    {
        return $this->filtrage->base($currency)->where('e.entry_date', '<', $asOf->addDay()->format('Y-m-d'));
    }
}
