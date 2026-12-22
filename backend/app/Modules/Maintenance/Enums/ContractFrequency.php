<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Enums;

enum ContractFrequency: string
{
    case Once = 'once';
    case Weekly = 'weekly';
    case Biweekly = 'biweekly';
    case Monthly = 'monthly';
    case Quarterly = 'quarterly';
    case Semiannual = 'semiannual';
    case Annual = 'annual';
}
