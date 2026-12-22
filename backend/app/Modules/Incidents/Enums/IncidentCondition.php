<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Enums;

enum IncidentCondition: string
{
    case New = 'new';
    case Ok = 'ok';
    case Damaged = 'damaged';
    case Missing = 'missing';
    case Broken = 'broken';
}
