<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Actions;

use App\Modules\Bookings\Data\QuoteData;
use App\Modules\Bookings\Data\StayRequestData;
use App\Modules\Bookings\Enums\ErrorCode;
use App\Modules\Bookings\Queries\Availability;
use App\Modules\Bookings\Support\StayPricing;
use App\Modules\Listings\PublicApi\ListingDirectory;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;

final readonly class QuoteAgencyStay
{
    public function __construct(
        private ListingDirectory $annonces,
        private StayPricing $tarifs,
        private Availability $disponibilites,
        private CurrentOrganization $contexte,
    ) {}

    /**
     * Calcul sans écriture, pour l'agence propriétaire de l'annonce : même tarification que la création, avec un prix par nuit négocié facultatif, et
     * la référence de la réservation qui chevauche le séjour, le cas échéant.
     */
    public function handle(StayRequestData $demande, ?int $nuitee): QuoteData
    {
        $annonce = $this->annonces->bookable($demande->listingRef);

        if ($annonce->organizationId !== $this->contexte->id()) {
            throw ErrorCode::ListingNotFound->problem();
        }

        $tarif = $this->tarifs->price($annonce, $demande->checkIn, $demande->checkOut, $demande->guests, $nuitee);
        $conflit = $this->disponibilites->firstConflict($annonce->id, $demande->checkIn, $demande->checkOut, CarbonImmutable::now());

        return new QuoteData($tarif, $conflit === null, $conflit?->reference);
    }
}
