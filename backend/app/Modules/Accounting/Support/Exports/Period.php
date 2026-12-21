<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Support\Exports;

use Carbon\CarbonImmutable;

final class Period
{
    public static function label(CarbonImmutable $from, CarbonImmutable $to): string
    {
        return 'Du '.$from->format('d/m/Y').' au '.$to->format('d/m/Y');
    }
}
