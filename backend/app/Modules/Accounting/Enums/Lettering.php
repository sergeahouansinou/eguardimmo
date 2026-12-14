<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Enums;

enum Lettering: string
{
    case All = 'all';
    case Open = 'open';
    case Matched = 'matched';
}
