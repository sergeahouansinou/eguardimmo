<?php

declare(strict_types=1);

namespace App\Modules\OwnerFunds\PublicApi;

use App\Modules\Banking\PublicApi\TrustAccountStatus;
use App\Modules\OwnerFunds\Data\TrustControlData;
use App\Modules\OwnerFunds\Support\ClosingBlockers;
use Carbon\CarbonImmutable;

/**
 * Contrôles lus par les écrans de fonds : motifs qui refuseraient la clôture d'un mois (ceux de l'action elle-même) et compte de
 * tiers ; suppose un contexte d'organisation.
 */
final readonly class OwnerClosingDirectory
{
    public function __construct(private ClosingBlockers $blocages, private TrustAccountStatus $banque) {}

    /**
     * @return list<string>
     */
    public function blockers(CarbonImmutable $month): array
    {
        return $this->blocages->for($month);
    }

    /**
     * Compte de tiers suivi et dernier rapprochement validé ; null sans compte de tiers déclaré.
     */
    public function trustAccount(): ?TrustControlData
    {
        $compte = $this->banque->current();

        return $compte === null ? null : new TrustControlData($compte->last4, $compte->bankName, $compte->reconciledOn, $compte->unexplainedDifference);
    }
}
