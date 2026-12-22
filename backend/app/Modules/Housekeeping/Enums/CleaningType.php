<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Enums;

enum CleaningType: string
{
    case Departure = 'departure';
    case Stay = 'stay';
    case Deep = 'deep';
    case Turndown = 'turndown';
    case Inspection = 'inspection';
}
