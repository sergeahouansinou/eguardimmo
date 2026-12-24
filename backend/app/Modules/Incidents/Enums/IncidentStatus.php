<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Enums;

enum IncidentStatus: string
{
    case Pending = 'pending';
    case InProgress = 'in_progress';
    case Resolved = 'resolved';
    case Ignored = 'ignored';
    case Cancelled = 'cancelled';
}
