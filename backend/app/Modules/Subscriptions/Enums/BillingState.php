<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Enums;

enum BillingState: string
{
    case Incomplete = 'incomplete';
    case Active = 'active';
    case PastDue = 'past_due';
    case Ended = 'ended';
}
