<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Enums;

enum PortfolioView: string
{
    case All = 'all';
    case Debt = 'debt';
    case Notice = 'notice';
    case Vacant = 'vacant';
    case MandateRenewal = 'mandate_renewal';
}
