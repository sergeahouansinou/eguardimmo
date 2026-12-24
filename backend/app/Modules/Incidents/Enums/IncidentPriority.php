<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Enums;

enum IncidentPriority: string
{
    case High = 'high';
    case Medium = 'medium';
    case Low = 'low';
}
