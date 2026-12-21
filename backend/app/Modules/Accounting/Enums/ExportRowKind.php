<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Enums;

enum ExportRowKind: string
{
    case Heading = 'heading';
    case Line = 'line';
    case Summary = 'summary';
}
