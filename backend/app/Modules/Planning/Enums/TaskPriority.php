<?php

declare(strict_types=1);

namespace App\Modules\Planning\Enums;

enum TaskPriority: string
{
    case Urgent = 'urgent';
    case Normal = 'normal';
    case Low = 'low';
}
