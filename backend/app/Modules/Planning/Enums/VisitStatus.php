<?php

declare(strict_types=1);

namespace App\Modules\Planning\Enums;

enum VisitStatus: string
{
    case Planned = 'planned';
    case Confirmed = 'confirmed';
    case Done = 'done';
    case NoShow = 'no_show';
}
