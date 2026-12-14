<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Queries;

use App\Modules\Accounting\Data\SubAccountData;
use App\Modules\Accounting\Data\SubAccountPageData;
use App\Modules\Accounting\Enums\BalanceSide;
use App\Modules\Accounting\Enums\ErrorCode;
use App\Modules\Accounting\Enums\Side;
use App\Modules\Accounting\Models\Account;
use App\Modules\Accounting\Support\LineFiltering;
use App\Modules\Accounting\Support\MoneyColumns;
use App\Modules\Parties\PublicApi\PartyDirectory;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Money\Currency;
use Money\Money;
use stdClass;

/**
 * Sous-comptes d'un compte, un par tiers, du plus gros solde au plus petit.
 */
final readonly class SubAccounts
{
    public function __construct(private LineFiltering $filtrage, private PartyDirectory $parties) {}

    /**
     * @param  non-empty-string  $currency
     */
    public function page(string $accountId, string $currency, CarbonImmutable $asOf, ?string $search, BalanceSide $side, int $page, int $perPage): SubAccountPageData
    {
        $compte = Account::query()->find($accountId) ?? throw ErrorCode::AccountNotFound->problem();
        $devise = new Currency($currency);

        $parTiers = $this->filtrage->base($currency)
            ->where('journal_lines.account_id', $compte->id)
            ->whereNotNull('journal_lines.party_id')
            ->where('e.entry_date', '<', $asOf->addDay()->format('Y-m-d'))
            ->when($search !== null, fn ($q) => $q->whereIn('journal_lines.party_id', $this->parties->idsMatching((string) $search)))
            ->groupBy('journal_lines.party_id')
            ->selectRaw('journal_lines.party_id as party_id, sum(journal_lines.debit) as debit, sum(journal_lines.credit) as credit, count(*) as n');

        match ($side) {
            BalanceSide::All => null,
            BalanceSide::Nonzero => $parTiers->havingRaw('sum(journal_lines.debit) <> sum(journal_lines.credit)'),
            BalanceSide::Debit => $parTiers->havingRaw('sum(journal_lines.debit) > sum(journal_lines.credit)'),
            BalanceSide::Credit => $parTiers->havingRaw('sum(journal_lines.credit) > sum(journal_lines.debit)'),
        };

        $source = DB::query()->fromSub($parTiers->toBase(), 's');
        $totaux = (clone $source)->selectRaw('count(*) as total, coalesce(sum(debit), 0) as debit, coalesce(sum(credit), 0) as credit')->first();
        $lignes = array_values($source
            ->orderByRaw('case when debit > credit then debit - credit else credit - debit end desc')
            ->orderBy('party_id')
            ->forPage($page, $perPage)
            ->get()->all());

        $ids = array_map(fn (stdClass $ligne): string => (string) $ligne->party_id, $lignes);
        $noms = $ids === [] ? [] : $this->parties->findMany($ids);

        return new SubAccountPageData(
            array_map(fn (stdClass $ligne): SubAccountData => new SubAccountData(
                (string) $ligne->party_id,
                ($noms[(string) $ligne->party_id] ?? null)?->displayName,
                $this->solde($compte, $ligne, $devise),
                (int) $ligne->n,
            ), $lignes),
            (int) ($totaux->total ?? 0),
            $this->solde($compte, $totaux, $devise),
            $page,
            $perPage,
        );
    }

    private function solde(Account $compte, ?object $somme, Currency $devise): Money
    {
        $debit = MoneyColumns::money($somme->debit ?? 0, $devise);
        $credit = MoneyColumns::money($somme->credit ?? 0, $devise);

        return $compte->role->normalSide() === Side::Debit ? $debit->subtract($credit) : $credit->subtract($debit);
    }
}
