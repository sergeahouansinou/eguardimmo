<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Enums;

enum LineSearchField: string
{
    case All = 'all';
    case Label = 'label';
    case Reference = 'reference';
    case Account = 'account';
    case Party = 'party';
    case Amount = 'amount';
}
