<?php

declare(strict_types=1);

namespace App\Modules\Banking\Queries;

use App\Modules\Accounting\PublicApi\BankBook;
use App\Modules\Banking\Data\BankingCountsData;
use App\Modules\Banking\Data\BankingOverviewData;
use App\Modules\Banking\Enums\AccountStatus;
use App\Modules\Banking\Enums\ErrorCode;
use App\Modules\Banking\Enums\LineState;
use App\Modules\Banking\Enums\ReconciliationStatus;
use App\Modules\Banking\Models\BankReconciliation;
use App\Modules\Banking\Models\BankStatement;
use App\Modules\Banking\Models\OrganizationBankAccount;
use App\Modules\Banking\Support\ReconciliationCalculator;
use Carbon\CarbonImmutable;
use Money\Currency;
use Money\Money;

/**
 * Chiffres d'en-tête du pointage. L'écart est `comptable − bancaire` à la date du dernier relevé : ce n'est pas l'écart inexpliqué d'un état de rapprochement.
 */
final readonly class BankingOverview
{
    public function __construct(
        private BankLines $lignes,
        private ReconciliationCalculator $calcul,
        private BankBook $livre,
    ) {}

    /**
     * Sans compte demandé : le compte de tiers actif, sinon le compte courant actif.
     */
    public function of(?string $accountId, CarbonImmutable $today): BankingOverviewData
    {
        $compte = $accountId === null
            ? OrganizationBankAccount::query()->where('status', AccountStatus::Active)->orderByDesc('ledger_role')->orderByDesc('id')->first()
            : (OrganizationBankAccount::query()->find($accountId) ?? throw ErrorCode::AccountNotFound->problem());

        if ($compte === null) {
            return new BankingOverviewData(null, null, null, null, null, null, 0, 0, 0, 0, 0, null, null);
        }

        $releve = BankStatement::query()->where('bank_account_id', $compte->id)->whereNull('voided_at')->orderByDesc('period_to')->orderByDesc('created_at')->orderByDesc('id')->first();
        $date = $releve === null ? $today : CarbonImmutable::parse($releve->period_to->toDateString());
        $devise = new Currency($compte->currency);
        $comptable = $this->livre->position($compte->ledger_role->accountRole(), $devise, $date)->balance;
        [$banque, $source] = $releve === null ? [null, null] : $this->calcul->latestBalance($compte, $date);
        $solde = $banque === null ? null : new Money($banque, $devise);
        $etats = $this->lignes->query(['account_id' => $compte->id])->reorder()->toBase()->selectRaw('state, count(*) as n')->groupBy('state')->pluck('n', 'state');
        $rapproche = BankReconciliation::query()->where('bank_account_id', $compte->id)->where('status', ReconciliationStatus::Validated)->orderByDesc('as_of')->first();

        return new BankingOverviewData(
            account: ['id' => $compte->id, 'label' => $compte->label, 'bank_name' => $compte->bank_name, 'last4' => $compte->identifier_last4, 'ledger_role' => $compte->ledger_role, 'currency' => $compte->currency],
            balanceAsOf: $date->toDateString(),
            bankBalance: $solde,
            bankBalanceSource: $source,
            bookBalance: $comptable,
            gap: $solde === null ? null : $comptable->subtract($solde),
            unmatched: (int) ($etats[LineState::Unmatched->value] ?? 0),
            suggested: $this->suggested($compte->id),
            matched: (int) ($etats[LineState::Matched->value] ?? 0),
            ignored: (int) ($etats[LineState::Ignored->value] ?? 0),
            reconciliations: BankReconciliation::query()->where('bank_account_id', $compte->id)->count(),
            lastStatement: $releve === null ? null : [
                'id' => $releve->id, 'period_from' => $releve->period_from->toDateString(), 'period_to' => $releve->period_to->toDateString(),
                'source' => $releve->source->value, 'imported_at' => $releve->created_at?->toIso8601String(),
            ],
            lastReconciledOn: $rapproche?->as_of->toDateString(),
        );
    }

    /**
     * Comptes actifs seulement : les lignes d'un compte fermé ne se pointent plus.
     */
    public function counts(): BankingCountsData
    {
        $actifs = OrganizationBankAccount::query()->where('status', AccountStatus::Active)->select('id');

        return new BankingCountsData(
            $this->lignes->query(['state' => LineState::Unmatched->value])->whereIn('bank_account_id', $actifs)->count(),
            $this->lignes->query(['suggested' => true])->whereIn('bank_account_id', $actifs)->count(),
        );
    }

    private function suggested(string $accountId): int
    {
        return $this->lignes->query(['account_id' => $accountId, 'suggested' => true])->count();
    }
}
