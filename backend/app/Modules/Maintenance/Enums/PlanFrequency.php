<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Enums;

use Carbon\CarbonImmutable;

enum PlanFrequency: string
{
    case Daily = 'daily';
    case Weekly = 'weekly';
    case Biweekly = 'biweekly';
    case Monthly = 'monthly';
    case Quarterly = 'quarterly';
    case Semiannual = 'semiannual';
    case Annual = 'annual';

    public function advance(CarbonImmutable $date): CarbonImmutable
    {
        return match ($this) {
            self::Daily => $date->addDay(),
            self::Weekly => $date->addWeek(),
            self::Biweekly => $date->addWeeks(2),
            self::Monthly => $date->addMonthNoOverflow(),
            self::Quarterly => $date->addMonthsNoOverflow(3),
            self::Semiannual => $date->addMonthsNoOverflow(6),
            self::Annual => $date->addYearNoOverflow(),
        };
    }
}
