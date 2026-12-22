<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Http\Controllers\Organization;

use App\Modules\Bookings\Actions\CancelAgencyBooking;
use App\Modules\Bookings\Http\Requests\CancelAgencyBookingRequest;
use App\Modules\Bookings\Http\Resources\OrganizationBookingResource;
use App\Modules\Bookings\Queries\BookingViews;

final class CancelOrganizationBookingController
{
    public function __invoke(string $booking, CancelAgencyBookingRequest $request, CancelAgencyBooking $annuler, BookingViews $vues): OrganizationBookingResource
    {
        $reservation = $annuler->handle((string) $request->user()?->getAuthIdentifier(), $booking, $request->reason());

        return new OrganizationBookingResource($vues->one($reservation, true, true));
    }
}
