<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Http\Controllers\Organization;

use App\Modules\Bookings\Actions\MarkBookingPaid;
use App\Modules\Bookings\Http\Resources\OrganizationBookingResource;
use App\Modules\Bookings\Queries\BookingViews;

final class MarkOrganizationBookingPaidController
{
    public function __invoke(string $booking, MarkBookingPaid $encaisser, BookingViews $vues): OrganizationBookingResource
    {
        return new OrganizationBookingResource($vues->one($encaisser->handle($booking), true, true));
    }
}
