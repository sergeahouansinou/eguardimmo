<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Enums;

enum LineOrder: string
{
    case Date = 'date';
    case Party = 'party';
    case Statement = 'statement';
}
