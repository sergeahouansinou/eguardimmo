<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Enums;

enum PortfolioSort: string
{
    case Address = 'address';
    case Reference = 'reference';
    case Letting = 'letting';
    case Mandant = 'mandant';
    case Tenant = 'tenant';
    case Rent = 'rent';
    case Debt = 'debt';
    case State = 'state';
}
