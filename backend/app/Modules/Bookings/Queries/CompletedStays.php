<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Queries;

use App\Modules\Bookings\Enums\BookingSource;
use App\Modules\Bookings\Enums\BookingStatus;
use App\Modules\Bookings\Models\Booking;
use App\Modules\Listings\PublicApi\StayVerifier;
use App\Shared\Tenancy\AcrossOrganizations;

/**
 * Séjour terminé d'un voyageur sur une annonce, lu hors contexte d'organisation : l'avis d'un voyageur n'en a pas.
 */
final class CompletedStays implements StayVerifier
{
    public function hasCompletedStay(string $userId, string $listingId): bool
    {
        return AcrossOrganizations::query(Booking::class)
            ->where('user_id', $userId)
            ->where('source', BookingSource::Traveler->value)
            ->where('listing_id', $listingId)
            ->where('status', BookingStatus::Completed->value)
            ->exists();
    }
}
