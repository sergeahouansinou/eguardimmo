<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Queries;

use App\Modules\Accounting\Data\LeaseHoldingData;
use App\Modules\Accounting\Data\ThirdPartyHoldingsData;
use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\Models\Account;
use App\Modules\Accounting\Models\JournalLine;
use App\Modules\Accounting\Support\MoneyColumns;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;
use Money\Currency;
use Money\Money;

/**
 * Détail par bail et par mandant de ce que l'équation de cantonnement (`Aggregates::trust`) totalise : même périmètre, mêmes
 * comptes, en un nombre constant de requêtes.
 */
final class ThirdPartyHoldings
{
    private const array APPELES = [AccountRole::OwnerRentCalled, AccountRole::OwnerChargesCalled, AccountRole::OwnerVatCalled];

    public function at(Currency $currency, CarbonImmutable $asOf): ThirdPartyHoldingsData
    {
        $comptes = Account::query()->pluck('role', 'id')->all();
        $mandants = [];

        foreach ($this->lignes($currency, $asOf)->whereIn('journal_lines.account_id', $this->ids($comptes, self::APPELES))->whereNotNull('journal_lines.lease_id')->whereNotNull('journal_lines.party_id')
            ->selectRaw('journal_lines.lease_id as lease_id, max(journal_lines.party_id) as party_id')->groupBy('journal_lines.lease_id')->toBase()->get() as $ligne) {
            $mandants[(string) $ligne->lease_id] = (string) $ligne->party_id;
        }

        $zero = new Money(0, $currency);
        $depots = [];
        $avances = [];
        $derniers = [];
        $baux = fn (): Builder => $this->lignes($currency, $asOf)->whereIn('journal_lines.lease_id', array_keys($mandants));

        foreach ([
            [AccountRole::SecurityDeposits, $baux()->whereIn('journal_lines.account_id', $this->ids($comptes, [AccountRole::SecurityDeposits]))],
            [AccountRole::TenantReceivable, $baux()->whereIn('journal_lines.account_id', $this->ids($comptes, [AccountRole::TenantReceivable]))->whereNull('journal_lines.item_id')],
        ] as [$role, $requete]) {
            foreach ($requete->selectRaw('journal_lines.lease_id as lease_id, coalesce(sum(journal_lines.debit), 0) as debit, coalesce(sum(journal_lines.credit), 0) as credit, max(e.entry_date) as dernier')->groupBy('journal_lines.lease_id')->toBase()->get() as $ligne) {
                $bail = (string) $ligne->lease_id;
                $solde = MoneyColumns::money($ligne->credit, $currency)->subtract(MoneyColumns::money($ligne->debit, $currency));

                if ($role === AccountRole::SecurityDeposits) {
                    $depots[$bail] = $solde;
                } else {
                    $avances[$bail] = $solde;
                }

                $derniers[$bail] = max($derniers[$bail] ?? '', substr((string) $ligne->dernier, 0, 10));
            }
        }

        $lignes = [];

        foreach ($mandants as $bail => $mandant) {
            if (($depots[$bail] ?? $zero)->isZero() && ($avances[$bail] ?? $zero)->isZero()) {
                continue;
            }

            $lignes[] = new LeaseHoldingData($bail, $mandant, $depots[$bail] ?? $zero, $avances[$bail] ?? $zero, $derniers[$bail] ?? null);
        }

        $dernierParMandant = [];

        foreach ($this->lignes($currency, $asOf)->whereIn('journal_lines.account_id', $this->ids($comptes, [AccountRole::OwnerPayable, AccountRole::PayoutsInTransit]))->whereNotNull('journal_lines.party_id')
            ->selectRaw('journal_lines.party_id as party_id, max(e.entry_date) as dernier')->groupBy('journal_lines.party_id')->toBase()->get() as $ligne) {
            $dernierParMandant[(string) $ligne->party_id] = substr((string) $ligne->dernier, 0, 10);
        }

        return new ThirdPartyHoldingsData($lignes, $dernierParMandant);
    }

    /**
     * @param  array<array-key, mixed>  $comptes
     * @param  list<AccountRole>  $roles
     * @return list<string>
     */
    private function ids(array $comptes, array $roles): array
    {
        return array_map(strval(...), array_keys(array_filter($comptes, fn (mixed $role): bool => in_array($role, $roles, true))));
    }

    /**
     * @return Builder<JournalLine>
     */
    private function lignes(Currency $currency, CarbonImmutable $asOf): Builder
    {
        return JournalLine::query()
            ->join('journal_entries as e', fn ($j) => $j->on('e.id', '=', 'journal_lines.journal_entry_id')->on('e.organization_id', '=', 'journal_lines.organization_id'))
            ->where('journal_lines.currency', $currency->getCode())
            ->where('e.entry_date', '<', $asOf->addDay()->format('Y-m-d'));
    }
}
