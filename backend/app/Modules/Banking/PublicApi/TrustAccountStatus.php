<?php

declare(strict_types=1);

namespace App\Modules\Banking\PublicApi;

use App\Modules\Banking\Data\TrustAccountData;
use App\Modules\Banking\Queries\TrustAccounts;

/**
 * Compte de tiers suivi de l'organisation courante : quatre derniers caractères et dernier rapprochement validé, jamais l'IBAN.
 */
final readonly class TrustAccountStatus
{
    public function __construct(private TrustAccounts $comptes) {}

    public function current(): ?TrustAccountData
    {
        return $this->comptes->current();
    }
}
