<?php

declare(strict_types=1);

namespace App\Modules\Planning\Enums;

enum TaskTab: string
{
    case Mine = 'mine';
    case Team = 'team';
    case Overdue = 'overdue';
    case Done = 'done';
}
