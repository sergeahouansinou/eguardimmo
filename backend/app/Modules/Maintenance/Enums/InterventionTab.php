<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Enums;

enum InterventionTab: string
{
    case Open = 'open';
    case Done = 'done';
    case Archived = 'archived';

    /**
     * @return list<string>
     */
    public function statuses(): array
    {
        return array_map(fn (InterventionStatus $s): string => $s->value, match ($this) {
            self::Open => InterventionStatus::open(),
            self::Done => [InterventionStatus::Completed, InterventionStatus::Invoiced, InterventionStatus::Closed],
            self::Archived => [InterventionStatus::Declined, InterventionStatus::Cancelled],
        });
    }
}
