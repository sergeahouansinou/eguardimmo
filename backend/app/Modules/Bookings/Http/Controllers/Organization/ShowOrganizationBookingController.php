<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Http\Controllers\Organization;

use App\Modules\Bookings\Http\Resources\OrganizationBookingResource;
use App\Modules\Bookings\Queries\BookingViews;
use App\Modules\Bookings\Queries\OrganizationBookings;

final class ShowOrganizationBookingController
{
    public function __invoke(string $booking, OrganizationBookings $reservations, BookingViews $vues): OrganizationBookingResource
    {
        return new OrganizationBookingResource($vues->one($reservations->find($booking), true, true));
    }
}
