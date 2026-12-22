<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Enums;

enum Transition: string
{
    case Start = 'start';
    case Complete = 'complete';
    case Inspect = 'inspect';
    case Reopen = 'reopen';
    case Cancel = 'cancel';

    /**
     * @return list<TaskStatus>
     */
    public function allowedFrom(): array
    {
        return match ($this) {
            self::Start => [TaskStatus::Pending],
            self::Complete => [TaskStatus::InProgress],
            self::Inspect, self::Reopen => [TaskStatus::Completed],
            self::Cancel => [TaskStatus::Pending, TaskStatus::InProgress],
        };
    }

    public function to(): TaskStatus
    {
        return match ($this) {
            self::Start, self::Reopen => TaskStatus::InProgress,
            self::Complete => TaskStatus::Completed,
            self::Inspect => TaskStatus::Inspected,
            self::Cancel => TaskStatus::Cancelled,
        };
    }
}
