<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Actions;

use App\Modules\Bookings\Enums\AgencyCancelReason;
use App\Modules\Bookings\Enums\BookingStatus;
use App\Modules\Bookings\Enums\ErrorCode;
use App\Modules\Bookings\Events\BookingCancelled;
use App\Modules\Bookings\Models\Booking;
use App\Modules\Bookings\Queries\OrganizationBookings;
use App\Modules\Bookings\Support\Calendar;
use App\Modules\Bookings\Support\RefundEstimate;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;

final readonly class CancelAgencyBooking
{
    public function __construct(private OrganizationBookings $reservations) {}

    /**
     * Annulation par l'agence propriétaire, tant que le séjour n'a pas commencé (arrivée aujourd'hui comprise). Remboursement constaté d'après la
     * politique figée à la réservation, sans mouvement d'argent, comme pour l'annulation du voyageur.
     */
    public function handle(string $userId, string $bookingId, AgencyCancelReason $motif): Booking
    {
        return DB::transaction(function () use ($userId, $bookingId, $motif): Booking {
            $reservation = $this->reservations->find($bookingId, true);
            $joursAvant = Calendar::daysUntil($reservation->check_in);

            if (! in_array($reservation->status, [BookingStatus::PendingPayment, BookingStatus::Confirmed], true) || $joursAvant < 0) {
                throw ErrorCode::BookingNotCancellable->problem();
            }

            $remboursement = RefundEstimate::minor($reservation->status, $reservation->total_minor, $reservation->cancellation_policy, $joursAvant);

            $reservation->forceFill([
                'status' => BookingStatus::Cancelled,
                'cancelled_at' => CarbonImmutable::now(),
                'cancel_reason' => $motif->stored(),
                'refund_minor' => $remboursement,
            ])->save();

            BookingCancelled::dispatch($reservation->id, $reservation->organization_id, $reservation->listing_id, $userId, $motif->stored(), $remboursement);

            return $reservation;
        });
    }
}
