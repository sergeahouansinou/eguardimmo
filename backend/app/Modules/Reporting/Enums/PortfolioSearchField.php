<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Enums;

enum PortfolioSearchField: string
{
    case All = 'all';
    case Unit = 'unit';
    case Address = 'address';
    case Tenant = 'tenant';
    case Reference = 'reference';
}
