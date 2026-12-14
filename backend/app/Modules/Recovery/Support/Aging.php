<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Support;

use Carbon\CarbonImmutable;

final class Aging
{
    public const array BUCKETS = ['0_30' => 30, '31_60' => 60, '61_90' => 90, 'over_90' => PHP_INT_MAX];

    public const array GROUPS = ['0_30' => 30, '31_90' => 90, 'over_90' => PHP_INT_MAX];

    public const array SEGMENTS = ['lt_10' => 9, '10_19' => 19, '20_30' => 30, 'over_30' => PHP_INT_MAX];

    public static function days(string $dueDate, CarbonImmutable $asOf): int
    {
        return (int) CarbonImmutable::parse($dueDate)->diffInDays($asOf);
    }

    /**
     * @param  non-empty-array<string, int>  $limits
     */
    public static function keyOf(int $days, array $limits): string
    {
        foreach ($limits as $cle => $limite) {
            if ($days <= $limite) {
                return $cle;
            }
        }

        return (string) array_key_last($limits);
    }
}
