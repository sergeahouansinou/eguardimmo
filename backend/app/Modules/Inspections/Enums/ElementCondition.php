<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Enums;

enum ElementCondition: string
{
    case Ok = 'ok';
    case New = 'new';
    case Damaged = 'damaged';
    case Missing = 'missing';
    case Broken = 'broken';
}
