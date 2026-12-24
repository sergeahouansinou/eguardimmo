<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Support;

use App\Modules\Bookings\Enums\BookingStatus;
use App\Modules\Listings\Enums\CancellationPolicy;

/**
 * Remboursement d'une annulation faite maintenant : une seule règle pour l'annulation et pour l'aperçu montré avant de confirmer.
 */
final class RefundEstimate
{
    public static function minor(BookingStatus $statut, int $totalMinor, CancellationPolicy $politique, int $joursAvant): int
    {
        return $statut === BookingStatus::Confirmed ? intdiv($totalMinor * $politique->refundPercent($joursAvant), 100) : 0;
    }

    public static function isCancellable(BookingStatus $statut, int $joursAvant): bool
    {
        return in_array($statut, [BookingStatus::PendingPayment, BookingStatus::Confirmed], true) && $joursAvant >= 1;
    }
}
