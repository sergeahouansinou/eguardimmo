<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Enums;

enum BalanceSide: string
{
    case All = 'all';
    case Nonzero = 'nonzero';
    case Debit = 'debit';
    case Credit = 'credit';
}
