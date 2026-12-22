<?php

declare(strict_types=1);

namespace App\Modules\Planning\Enums;

enum UnavailabilityType: string
{
    case Leave = 'leave';
    case Sick = 'sick';
    case Personal = 'personal';
    case Training = 'training';
    case Other = 'other';
}
