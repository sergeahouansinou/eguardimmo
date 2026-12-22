<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Enums;

enum RoomCondition: string
{
    case Clean = 'clean';
    case Dirty = 'dirty';
    case Inspected = 'inspected';
    case OutOfService = 'out_of_service';
    case Unavailable = 'unavailable';

    public function isBlocked(): bool
    {
        return $this === self::OutOfService || $this === self::Unavailable;
    }
}
