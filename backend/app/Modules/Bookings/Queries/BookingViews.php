<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Queries;

use App\Modules\Bookings\Data\BookingViewData;
use App\Modules\Bookings\Data\CancellationPreviewData;
use App\Modules\Bookings\Enums\BookingSource;
use App\Modules\Bookings\Enums\BookingStatus;
use App\Modules\Bookings\Models\Booking;
use App\Modules\Bookings\Support\Calendar;
use App\Modules\Bookings\Support\Refund;
use App\Modules\Identity\Models\User;
use App\Modules\Listings\PublicApi\ListingDirectory;
use Carbon\CarbonImmutable;

final readonly class BookingViews
{
    public function __construct(private ListingDirectory $annonces) {}

    /**
     * @param  list<Booking>  $reservations
     * @return list<BookingViewData>
     */
    public function many(array $reservations, bool $withTraveler, bool $withCancellation = false): array
    {
        $annonces = $this->annonces->summaries(array_values(array_unique(array_map(fn (Booking $b): string => $b->listing_id, $reservations))));
        $prenoms = $withTraveler ? $this->firstNames($reservations) : [];

        return array_map(fn (Booking $b): BookingViewData => new BookingViewData(
            id: $b->id,
            reference: $b->reference,
            listing: $annonces[$b->listing_id] ?? null,
            checkIn: $b->check_in,
            checkOut: $b->check_out,
            nights: $b->nights,
            guests: $b->guests,
            nightlyMinor: $b->nightly_minor,
            subtotalMinor: $b->subtotal_minor,
            serviceFeeMinor: $b->service_fee_minor,
            totalMinor: $b->total_minor,
            currency: $b->currency,
            cancellationPolicy: $b->cancellation_policy,
            status: $b->status,
            expiresAt: $b->expires_at === null ? null : CarbonImmutable::instance($b->expires_at),
            confirmedAt: $b->confirmed_at === null ? null : CarbonImmutable::instance($b->confirmed_at),
            cancelledAt: $b->cancelled_at === null ? null : CarbonImmutable::instance($b->cancelled_at),
            cancelReason: $b->cancel_reason,
            refundMinor: $b->refund_minor,
            travelerFirstName: $withTraveler ? ($b->source === BookingSource::Agency ? $b->guest_first_name : ($prenoms[$b->user_id] ?? null)) : null,
            source: $b->source,
            serviceFeeBasisPoints: $b->service_fee_basis_points,
            createdAt: CarbonImmutable::instance($b->created_at ?? now()),
            cancellation: $withCancellation ? $this->preview($b) : null,
        ), $reservations);
    }

    public function one(Booking $reservation, bool $withTraveler = false, bool $withCancellation = false): BookingViewData
    {
        return $this->many([$reservation], $withTraveler, $withCancellation)[0];
    }

    private function preview(Booking $reservation): CancellationPreviewData
    {
        $jours = Calendar::daysUntil($reservation->check_in);
        $active = in_array($reservation->status, [BookingStatus::PendingPayment, BookingStatus::Confirmed], true);

        return new CancellationPreviewData(
            $reservation->cancellation_policy,
            $active && $jours >= 0,
            $jours,
            $reservation->cancellation_policy->refundPercent($jours),
            Refund::minor($reservation, $jours),
        );
    }

    /**
     * L'hôte voit le prénom du voyageur, rien d'autre de son compte. Une réservation saisie par l'agence porte déjà le prénom du voyageur : aucun compte à lire.
     *
     * @param  list<Booking>  $reservations
     * @return array<string, string>
     */
    private function firstNames(array $reservations): array
    {
        $ids = [];

        foreach ($reservations as $reservation) {
            if ($reservation->source === BookingSource::Traveler) {
                $ids[$reservation->user_id] = $reservation->user_id;
            }
        }

        $prenoms = [];

        foreach (User::query()->withTrashed()->whereIn('id', array_values($ids))->pluck('name', 'id') as $id => $nom) {
            $prenoms[(string) $id] = explode(' ', trim((string) $nom))[0];
        }

        return $prenoms;
    }
}
