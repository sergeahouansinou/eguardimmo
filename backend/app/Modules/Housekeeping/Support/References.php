<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Support;

use App\Modules\Housekeeping\Models\HousekeepingTask;

final class References
{
    private const int ESSAIS = 8;

    /**
     * Six caractères hexadécimaux au hasard, uniques dans l'organisation courante (la contrainte d'unicité reste le dernier garde-fou).
     */
    public static function next(): string
    {
        for ($essai = 0; $essai < self::ESSAIS; $essai++) {
            $reference = 'HK-'.mb_strtoupper(bin2hex(random_bytes(3)));

            if (! HousekeepingTask::query()->where('reference', $reference)->exists()) {
                return $reference;
            }
        }

        return 'HK-'.mb_strtoupper(bin2hex(random_bytes(3)));
    }
}
