<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Support;

use App\Shared\Countries\CountryRegistry;
use DateTimeZone;

final class OrganizationTimezone
{
    public const string FALLBACK = 'Europe/Paris';

    public const array DEFAULTS = [
        'FR' => 'Europe/Paris',
        'BE' => 'Europe/Brussels',
        'LU' => 'Europe/Luxembourg',
        'CA' => 'America/Toronto',
    ];

    public static function defaultFor(string $country): string
    {
        return CountryRegistry::get($country)->timezone;
    }

    public static function isValid(string $timezone): bool
    {
        return in_array($timezone, DateTimeZone::listIdentifiers(), true);
    }
}
