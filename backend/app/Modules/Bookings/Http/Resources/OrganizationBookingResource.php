<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Http\Resources;

use App\Modules\Bookings\Data\BookingViewData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Représentation de l'hôte : le prénom du voyageur, jamais son identifiant ni ses coordonnées. `cancellation` n'est rendu que sur la fiche.
 *
 * @property BookingViewData $resource
 */
final class OrganizationBookingResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $b = $this->resource;
        $montant = fn (int $unites): array => ['amount' => $unites, 'currency' => $b->currency];

        return [
            'id' => $b->id,
            'reference' => $b->reference,
            'status' => $b->status->value,
            'source' => $b->source->value,
            'listing' => $b->listing === null ? null : ['ref' => $b->listing->ref, 'title' => $b->listing->title, 'city' => $b->listing->cityName],
            'traveler' => ['first_name' => $b->travelerFirstName],
            'check_in' => $b->checkIn,
            'check_out' => $b->checkOut,
            'nights' => $b->nights,
            'guests' => $b->guests,
            'nightly' => $montant($b->nightlyMinor),
            'subtotal' => $montant($b->subtotalMinor),
            'service_fee' => $montant($b->serviceFeeMinor),
            'service_fee_rate' => $b->serviceFeeBasisPoints,
            'total' => $montant($b->totalMinor),
            'cancellation_policy' => $b->cancellationPolicy->value,
            'created_at' => $b->createdAt->toIso8601String(),
            'expires_at' => $b->expiresAt?->toIso8601String(),
            'confirmed_at' => $b->confirmedAt?->toIso8601String(),
            'cancelled_at' => $b->cancelledAt?->toIso8601String(),
            'cancel_reason' => $b->cancelReason,
            'refund' => $b->refundMinor === null ? null : $montant($b->refundMinor),
            ...($b->cancellation === null ? [] : ['cancellation' => [
                'policy' => $b->cancellation->policy->value,
                'rules' => $b->cancellation->policy->rules(),
                'cancellable' => $b->cancellation->cancellable,
                'days_until_arrival' => $b->cancellation->daysUntilArrival,
                'refund_percent' => $b->cancellation->refundPercent,
                'refund' => $montant($b->cancellation->refundMinor),
            ]]),
        ];
    }
}
