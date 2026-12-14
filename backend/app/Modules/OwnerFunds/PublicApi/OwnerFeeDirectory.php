<?php

declare(strict_types=1);

namespace App\Modules\OwnerFunds\PublicApi;

use App\Modules\OwnerFunds\Data\MandateFeePeriodData;
use App\Modules\OwnerFunds\Queries\MandateFees;
use Carbon\CarbonImmutable;

/**
 * Lecture des honoraires de gestion par mandat et par lot sur une période ; suppose un contexte d'organisation. N'écrit rien.
 */
final readonly class OwnerFeeDirectory
{
    public function __construct(private MandateFees $honoraires) {}

    /**
     * Vrai quand les fonds des mandants sont activés pour l'organisation.
     */
    public function isActive(): bool
    {
        return $this->honoraires->isActive();
    }

    public function vatRatePcm(CarbonImmutable $date): int
    {
        return $this->honoraires->vatRatePcm($date);
    }

    /**
     * Une ligne par mandat qui a un appel, un encaissement ou un relevé entre les deux dates (incluses), en un nombre de
     * requêtes indépendant du nombre de mandats.
     *
     * @return list<MandateFeePeriodData>
     */
    public function between(CarbonImmutable $from, CarbonImmutable $to, CarbonImmutable $today, ?string $mandantPartyId = null): array
    {
        return $this->honoraires->between($from, $to, $today, $mandantPartyId);
    }
}
