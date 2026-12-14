<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Queries;

use App\Modules\Accounting\Data\LeaseMovementsData;
use App\Modules\Accounting\Data\LineFilters;
use App\Modules\Accounting\Data\LinePageData;
use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\Enums\Journal;
use App\Modules\Accounting\Enums\SourceType;
use App\Modules\Accounting\Models\Account;
use App\Modules\Accounting\Support\LineFiltering;
use App\Modules\Accounting\Support\MoneyColumns;
use Carbon\CarbonImmutable;
use Illuminate\Database\Query\Builder;
use Money\Currency;
use Money\Money;

/**
 * Compte d'un bail paginé, avec le résumé depuis l'entrée dans les lieux.
 */
final readonly class LeaseMovements
{
    public function __construct(
        private LineFiltering $filtrage,
        private JournalLines $lignes,
        private Balances $soldes,
        private LastPayments $derniersPaiements,
    ) {}

    /**
     * `$filtres` porte le bail, la période et les filtres d'affichage ; le compte locataire est fixé ici.
     */
    public function of(LineFilters $filtres, CarbonImmutable $today): LeaseMovementsData
    {
        $devise = new Currency($filtres->currency);
        $bail = (string) $filtres->leaseId;
        $zero = new Money(0, $devise);
        $compte = Account::query()->where('role', AccountRole::TenantReceivable->value)->value('id');
        $depot = $this->soldes->accountOnLease(AccountRole::SecurityDeposits, $bail, $devise, $today);

        if (! is_string($compte)) {
            return new LeaseMovementsData($zero, $zero, $zero, $zero, $today->format('Y-m-d'), $zero, $zero, $zero, $depot, null,
                new LinePageData([], [], 0, $zero, $zero, [], $filtres->page, $filtres->perPage));
        }

        $lignesDuBail = fn () => $this->filtrage->base($filtres->currency)->where('journal_lines.account_id', $compte)->where('journal_lines.lease_id', $bail);
        $debut = $filtres->from?->format('Y-m-d') ?? '0000-00-00';
        $fin = ($filtres->to ?? $today)->addDay()->format('Y-m-d');
        $demain = $today->addDay()->format('Y-m-d');

        $periode = $lignesDuBail()->selectRaw(
            'coalesce(sum(case when e.entry_date < ? then journal_lines.debit else 0 end), 0) as debit_avant, '
            .'coalesce(sum(case when e.entry_date < ? then journal_lines.credit else 0 end), 0) as credit_avant, '
            .'coalesce(sum(case when e.entry_date >= ? and e.entry_date < ? then journal_lines.debit else 0 end), 0) as debit, '
            .'coalesce(sum(case when e.entry_date >= ? and e.entry_date < ? then journal_lines.credit else 0 end), 0) as credit, '
            .'coalesce(sum(case when e.entry_date < ? then journal_lines.debit else 0 end), 0) as debit_au_jour, '
            .'coalesce(sum(case when e.entry_date < ? then journal_lines.credit else 0 end), 0) as credit_au_jour',
            [$debut, $debut, $debut, $fin, $debut, $fin, $demain, $demain],
        )->toBase()->first();

        $reglements = $lignesDuBail()
            ->where('e.journal', Journal::Bank->value)
            ->whereIn('e.source_type', [SourceType::Payment->value, SourceType::BankLine->value])
            ->where('e.entry_date', '<', $demain)
            ->whereNotExists(fn (Builder $q) => $q->from('journal_entries as r')->whereColumn('r.reversal_of_id', 'e.id')->whereColumn('r.organization_id', 'e.organization_id'))
            ->selectRaw('coalesce(sum(journal_lines.debit), 0) as debit, coalesce(sum(journal_lines.credit), 0) as credit')
            ->toBase()->first();

        $montant = fn (mixed $valeur): Money => MoneyColumns::money($valeur ?? 0, $devise);
        $ouverture = $montant($periode->debit_avant ?? 0)->subtract($montant($periode->credit_avant ?? 0));
        $debit = $montant($periode->debit ?? 0);
        $credit = $montant($periode->credit ?? 0);
        $solde = $montant($periode->debit_au_jour ?? 0)->subtract($montant($periode->credit_au_jour ?? 0));
        $regle = $montant($reglements->credit ?? 0)->subtract($montant($reglements->debit ?? 0));

        return new LeaseMovementsData(
            opening: $ouverture,
            debit: $debit,
            credit: $credit,
            closing: $ouverture->add($debit)->subtract($credit),
            asOf: $today->format('Y-m-d'),
            balance: $solde,
            called: $solde->add($regle),
            paid: $regle,
            depositHeld: $depot,
            lastPaymentOn: $this->derniersPaiements->of([$bail], $devise, $today)[$bail] ?? null,
            page: $this->lignes->page($filtres->withAccount($compte)),
        );
    }
}
