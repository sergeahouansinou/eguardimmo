<?php

declare(strict_types=1);

namespace App\Modules\OwnerFunds\PublicApi;

use App\Modules\OwnerFunds\Data\FeeAmountsData;
use App\Modules\OwnerFunds\Data\MandantPayoutHistoryData;
use App\Modules\OwnerFunds\Data\PayoutBatchViewData;
use App\Modules\OwnerFunds\Data\PayoutLineData;
use App\Modules\OwnerFunds\Data\PayoutRunData;
use App\Modules\OwnerFunds\Queries\MandantPayouts;
use App\Modules\OwnerFunds\Queries\PayoutBoard;
use App\Modules\OwnerFunds\Support\FeeEstimator;
use Carbon\CarbonImmutable;

/**
 * Lecture des reversements et des honoraires d'un mandant pour les autres modules ; suppose un contexte d'organisation.
 */
final readonly class OwnerPayoutDirectory
{
    public function __construct(private MandantPayouts $reversements, private FeeEstimator $honoraires, private PayoutBoard $tableau) {}

    /**
     * Reversements en attente, versés ou retournés : jamais un brouillon, un élément inclus ou exclu.
     */
    public function history(string $mandantPartyId, int $limit): MandantPayoutHistoryData
    {
        return $this->reversements->of($mandantPartyId, $limit);
    }

    /**
     * Honoraires du mois calculés sur les encaissements à ce jour, sans rien écrire ; null sans fonds mandants actifs,
     * sans mandat en cours ou si un barème ne dit pas sa base.
     */
    public function feeEstimate(string $mandantPartyId, CarbonImmutable $today): ?FeeAmountsData
    {
        return $this->honoraires->currentMonth($mandantPartyId, $today);
    }

    public function batch(string $id): ?PayoutBatchViewData
    {
        return $this->tableau->batch($id);
    }

    /**
     * @return array{items: list<PayoutLineData>, next: string|null}
     */
    public function paid(?string $mandantPartyId, int $perPage, ?string $cursor): array
    {
        return $this->tableau->paid($mandantPartyId, $perPage, $cursor);
    }

    public function paidCount(): int
    {
        return $this->tableau->paidCount();
    }

    /**
     * @return array<string, PayoutLineData> par mandant
     */
    public function live(): array
    {
        return $this->tableau->live();
    }

    /**
     * @return array<string, array{full: bool, reserve: int}> par mandant
     */
    public function holds(): array
    {
        return $this->tableau->holds();
    }

    public function lastRun(): ?PayoutRunData
    {
        return $this->tableau->lastRun();
    }
}
