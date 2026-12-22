<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Enums;

enum TaskStatus: string
{
    case Pending = 'pending';
    case InProgress = 'in_progress';
    case Completed = 'completed';
    case Inspected = 'inspected';
    case Cancelled = 'cancelled';

    public function isDone(): bool
    {
        return $this === self::Completed || $this === self::Inspected;
    }
}
