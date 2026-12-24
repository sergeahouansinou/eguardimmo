<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Enums;

enum BookingSource: string
{
    case Traveler = 'traveler';
    case Agency = 'agency';
}
