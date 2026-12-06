<?php

declare(strict_types=1);

namespace App\Modules\Rent\Legacy;

use Carbon\CarbonImmutable;

final class LegacyRentValues
{
    public static function moment(mixed $value): ?CarbonImmutable
    {
        if (! is_string($value) || preg_match('/^[12]\d{3}-\d{2}-\d{2}/', $value) !== 1) {
            return null;
        }

        return CarbonImmutable::parse($value);
    }

    public static function date(mixed $value): ?string
    {
        return self::moment($value)?->toDateString();
    }

    public static function text(mixed $value, int $max): ?string
    {
        $texte = is_string($value) || is_int($value) ? trim((string) $value) : '';

        return $texte === '' ? null : mb_substr($texte, 0, $max);
    }
}
