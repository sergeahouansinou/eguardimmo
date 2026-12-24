<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Enums;

enum AgencyCancelReason: string
{
    case TravelerRequest = 'traveler_request';
    case UnitUnavailable = 'unit_unavailable';
    case Other = 'other';

    /**
     * Valeur gardée sur la réservation : le préfixe distingue l'annulation de l'agence de celle du voyageur (`traveler_cancelled`).
     */
    public function stored(): string
    {
        return 'agency_'.$this->value;
    }
}
