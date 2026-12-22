<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Enums;

enum InspectionStatus: string
{
    case InProgress = 'in_progress';
    case Recorded = 'recorded';
    case Published = 'published';
}
