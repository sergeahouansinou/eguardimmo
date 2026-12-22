<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Support;

use App\Modules\Bookings\Enums\BookingStatus;
use App\Modules\Bookings\Models\Booking;

/**
 * Remboursement constaté d'une annulation, d'après la politique figée à la réservation. Une réservation non payée n'en donne aucun : rien n'a été encaissé.
 */
final class Refund
{
    public static function minor(Booking $reservation, int $joursAvant): int
    {
        if ($reservation->status !== BookingStatus::Confirmed) {
            return 0;
        }

        return intdiv($reservation->total_minor * $reservation->cancellation_policy->refundPercent($joursAvant), 100);
    }
}
