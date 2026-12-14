<?php

declare(strict_types=1);

namespace App\Modules\OwnerFunds\Support;

use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\PublicApi\LedgerReader;
use App\Modules\Banking\PublicApi\BankReconciliationStatus;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\OwnerFunds\Enums\PayoutItemStatus;
use App\Modules\OwnerFunds\Models\PayoutItem;
use Carbon\CarbonImmutable;

/**
 * Motifs bloquants propres aux fonds des mandants : écart de cantonnement et `PayoutsInTransit` différent de la somme des
 * reversements en attente (ADR 0031, décision 5), plus l'état de rapprochement bancaire de chaque compte suivi (ADR 0035 :
 * `bank_reconciliation_missing`, `bank_reconciliation_stale`).
 */
final readonly class ClosingBlockers
{
    public function __construct(
        private LedgerReader $lecteur,
        private TrustGuard $cantonnement,
        private OrganizationDirectory $organisations,
        private BankReconciliationStatus $rapprochement,
    ) {}

    /**
     * @return list<string>
     */
    public function for(CarbonImmutable $month): array
    {
        $motifs = [];

        if (! $this->cantonnement->coverage()->covered) {
            $motifs[] = 'trust_funds_gap';
        }

        $devise = $this->organisations->currency();
        $enAttente = (int) PayoutItem::query()->where('status', PayoutItemStatus::Pending->value)->sum('net_amount');

        if ((int) $this->lecteur->accountBalance(AccountRole::PayoutsInTransit, $devise)->getAmount() !== $enAttente) {
            $motifs[] = 'payouts_in_transit_mismatch';
        }

        return [...$motifs, ...$this->rapprochement->closingBlockers($month, thirdPartyFunds: true)];
    }
}
