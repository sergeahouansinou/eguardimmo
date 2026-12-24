<?php

declare(strict_types=1);

namespace App\Modules\Planning\Enums;

enum ServiceType: string
{
    case Morning = 'morning';
    case Afternoon = 'afternoon';
    case Evening = 'evening';
    case Night = 'night';
    case FullDay = 'full_day';
    case Custom = 'custom';

    public function defaultColor(): string
    {
        return match ($this) {
            self::Morning => '#7FB8C7',
            self::Afternoon, self::Night, self::FullDay => '#1A6F84',
            self::Evening => '#0B2E38',
            self::Custom => '#145A6B',
        };
    }
}
