<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Enums;

enum BillingInterval: string
{
    case Month = 'month';
    case Year = 'year';
}
