<?php

declare(strict_types=1);

namespace App\Modules\Leases\PublicApi;

use App\Modules\Leases\Jurisdictions\LeaseRegimes;
use Carbon\CarbonImmutable;

/**
 * Règles du régime d'un bail pour les autres modules ; un régime inconnu du registre ne donne aucune règle (null).
 */
final readonly class RegimeRules
{
    public function __construct(private LeaseRegimes $regimes) {}

    /**
     * @param  array<string, mixed>  $jurisdictionData
     */
    public function tenantNoticeMonths(string $jurisdiction, string $regimeKey, array $jurisdictionData): ?int
    {
        if (! $this->regimes->supports($jurisdiction, $regimeKey)) {
            return null;
        }

        return $this->regimes->for($jurisdiction, $regimeKey)->tenantNoticeMonths($jurisdictionData);
    }

    /**
     * @param  array<string, mixed>  $jurisdictionData
     */
    public function landlordNoticeMonths(string $jurisdiction, string $regimeKey, array $jurisdictionData): ?int
    {
        if (! $this->regimes->supports($jurisdiction, $regimeKey)) {
            return null;
        }

        return $this->regimes->for($jurisdiction, $regimeKey)->landlordNoticeMonths($jurisdictionData);
    }

    /**
     * Première date à laquelle le loyer peut être révisé ; null si le régime n'admet pas de révision.
     *
     * @param  array<string, mixed>  $jurisdictionData
     */
    public function nextRevisionDate(string $jurisdiction, string $regimeKey, string $startsOn, ?string $lastRevisionOn, array $jurisdictionData): ?string
    {
        if (! $this->regimes->supports($jurisdiction, $regimeKey)) {
            return null;
        }

        return $this->regimes->for($jurisdiction, $regimeKey)->nextRevisionDate(
            CarbonImmutable::parse($startsOn),
            $lastRevisionOn === null ? null : CarbonImmutable::parse($lastRevisionOn),
            $jurisdictionData,
        )?->toDateString();
    }
}
