<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Support;

use App\Shared\Countries\CountryRegistry;
use Money\Currency;

final class OrganizationCurrency
{
    /**
     * Devise du siège : chaque pays accepté a une seule devise.
     */
    public static function of(string $country): Currency
    {
        return new Currency(CountryRegistry::get($country)->currency);
    }
}
