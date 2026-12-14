<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Support;

use App\Modules\Leases\Data\LeaseData;
use App\Modules\Leases\Enums\LeasePhase;
use App\Modules\Leases\Enums\LeaseStatus;
use Carbon\CarbonImmutable;

/**
 * Situation d'un bail à un jour donné. Le départ préavisé termine le bail au même titre que son terme (définition de
 * l'occupation), pour que les listes s'accordent avec le parc.
 */
final class LeaseClock
{
    /**
     * @return ?string Y-m-d, exclu
     */
    public static function effectiveEnd(LeaseData $bail): ?string
    {
        $fins = array_filter([$bail->endsOn, $bail->noticeDepartureOn]);

        return $fins === [] ? null : min($fins);
    }

    public static function phase(LeaseData $bail, string $jour): LeasePhase
    {
        $fin = self::effectiveEnd($bail);

        return match (true) {
            $bail->status === LeaseStatus::Draft => LeasePhase::Draft,
            $bail->status === LeaseStatus::Cancelled, $bail->status === LeaseStatus::Terminated && $bail->endsOn === null => LeasePhase::Ended,
            $fin !== null && $jour >= $fin => LeasePhase::Ended,
            $jour < $bail->startsOn => LeasePhase::Upcoming,
            $bail->noticeReceivedOn !== null && $jour >= $bail->noticeReceivedOn => LeasePhase::Notice,
            default => LeasePhase::Running,
        };
    }

    /**
     * Le jour où se lisent loyer et locataires d'un bail : aujourd'hui, borné à sa durée.
     */
    public static function referenceDay(LeaseData $bail, string $jour): string
    {
        $fin = self::effectiveEnd($bail);
        $borne = $fin === null ? $jour : min($jour, CarbonImmutable::parse($fin)->subDay()->toDateString());

        return max($borne, $bail->startsOn);
    }

    public static function lastDay(?string $finExclue): ?string
    {
        return $finExclue === null ? null : CarbonImmutable::parse($finExclue)->subDay()->toDateString();
    }

    /**
     * Durée en mois pleins les plus proches entre deux dates.
     */
    public static function months(string $de, string $a): int
    {
        return intdiv((int) CarbonImmutable::parse($de)->diffInDays(CarbonImmutable::parse($a)) + 15, 30);
    }
}
