<?php

declare(strict_types=1);

namespace App\Modules\OwnerFunds\Support;

use App\Modules\Accounting\PublicApi\LedgerReader;
use App\Modules\Invoicing\PublicApi\ManagementFeeInvoices;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\OwnerFunds\Data\FeeAmountsData;
use Carbon\CarbonImmutable;

/**
 * Honoraires du mois en cours sur les encaissements à ce jour, avec le barème et les règles de la facturation mensuelle.
 */
final readonly class FeeEstimator
{
    public function __construct(
        private LedgerReader $lecteur,
        private FeeMovements $mouvements,
        private FeeCalculator $calcul,
        private ManagementFeeInvoices $factures,
        private OrganizationDirectory $organisations,
    ) {}

    public function currentMonth(string $mandantPartyId, CarbonImmutable $today): ?FeeAmountsData
    {
        if ($this->lecteur->ownerFundsCutoverAt() === null) {
            return null;
        }

        $mandats = array_values(array_filter(
            $this->mouvements->schedules($mandantPartyId, $today),
            fn ($m): bool => $m->endsOn > $today->startOfMonth()->toDateString(),
        ));

        if ($mandats === []) {
            return null;
        }

        $devise = $this->organisations->currency();
        $taux = $this->factures->vatRatePcm($today);
        $parMandat = $this->mouvements->byMandate($mandantPartyId, $mandats, $devise, $today->startOfMonth(), $today);
        $net = $taxe = $brut = 0;
        $minimum = false;

        foreach ($mandats as $mandat) {
            $encaisses = $parMandat[$mandat->mandateId] ?? [];

            if ($encaisses === []) {
                continue;
            }

            $segments = $this->mouvements->segments($mandat, $encaisses, $today);

            if ($segments === null) {
                continue;
            }

            foreach ($segments as $segment) {
                if ($segment->term->feeBase === null) {
                    return null;
                }
            }

            $resultat = $this->calcul->compute($segments, $taux, $devise);
            $net += $resultat->net;
            $taxe += $resultat->tax;
            $brut += $resultat->gross;
            $minimum = $minimum || $resultat->minimumApplied;
        }

        return new FeeAmountsData('estimate', $net, $taxe, $brut, $minimum);
    }
}
