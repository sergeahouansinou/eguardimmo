<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Support;

final class StayRules
{
    public const int MAX_NIGHTLY_MINOR = 100_000_000;

    /**
     * @return array<string, list<string>>
     */
    public static function fields(): array
    {
        return [
            'check_in' => ['required', 'date_format:Y-m-d', 'after_or_equal:'.Calendar::today()->toDateString(), 'before:'.Calendar::today()->addYears(2)->toDateString()],
            'check_out' => ['required', 'date_format:Y-m-d', 'after:check_in'],
            'guests' => ['required', 'integer', 'min:1', 'max:50'],
        ];
    }

    /**
     * Séjour saisi par l'agence : l'annonce par sa référence publique, les dates, les voyageurs et, facultativement, un prix par nuit négocié.
     *
     * @return array<string, list<string>>
     */
    public static function agencyFields(): array
    {
        return [
            'listing_ref' => ['required', 'string', 'regex:/^[a-z2-9]{12}$/'],
            ...self::fields(),
            'nightly_price_minor' => ['nullable', 'integer', 'min:1', 'max:'.self::MAX_NIGHTLY_MINOR],
        ];
    }
}
