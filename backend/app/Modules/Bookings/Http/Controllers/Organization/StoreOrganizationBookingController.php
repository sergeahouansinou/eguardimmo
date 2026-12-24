<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Http\Controllers\Organization;

use App\Modules\Bookings\Actions\CreateBooking;
use App\Modules\Bookings\Http\Requests\StoreAgencyBookingRequest;
use App\Modules\Bookings\Http\Resources\OrganizationBookingResource;
use App\Modules\Bookings\Http\Support\IdempotencyHeader;
use App\Modules\Bookings\Queries\BookingViews;
use Illuminate\Http\JsonResponse;

final class StoreOrganizationBookingController
{
    public function __invoke(StoreAgencyBookingRequest $request, CreateBooking $reserver, BookingViews $vues): JsonResponse
    {
        $resultat = $reserver->handle((string) $request->user()?->getAuthIdentifier(), $request->toData(), IdempotencyHeader::read($request), $request->toAgencyData());

        return (new OrganizationBookingResource($vues->one($resultat['booking'], true, true)))->response()->setStatusCode($resultat['replayed'] ? 200 : 201);
    }
}
