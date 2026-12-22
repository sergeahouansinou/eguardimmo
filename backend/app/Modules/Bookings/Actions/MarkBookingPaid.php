<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Actions;

use App\Modules\Bookings\Enums\BookingSource;
use App\Modules\Bookings\Enums\ErrorCode;
use App\Modules\Bookings\Models\Booking;
use App\Modules\Bookings\Queries\OrganizationBookings;

final readonly class MarkBookingPaid
{
    public function __construct(
        private OrganizationBookings $reservations,
        private ConfirmBooking $confirmer,
    ) {}

    /**
     * L'agence constate un règlement reçu hors plateforme (aucun PSP n'est branché) : même confirmation que celle d'un paiement, refusée une fois le
     * délai de paiement écoulé ou la réservation annulée. Rejouable. Réservé aux réservations saisies par l'agence : une réservation voyageur ne se
     * confirme que par un vrai paiement, faute de quoi l'agence pourrait fabriquer des séjours vérifiés.
     */
    public function handle(string $bookingId): Booking
    {
        $reservation = $this->reservations->find($bookingId);

        if ($reservation->source !== BookingSource::Agency) {
            throw ErrorCode::BookingNotConfirmable->problem();
        }

        return $this->confirmer->handle($reservation->id);
    }
}
