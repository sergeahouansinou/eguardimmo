<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Enums;

enum EquipmentCategory: string
{
    case Plumbing = 'plumbing';
    case Electrical = 'electrical';
    case Hvac = 'hvac';
    case Elevator = 'elevator';
    case FireSafety = 'fire_safety';
    case Security = 'security';
    case Appliance = 'appliance';
    case Structure = 'structure';
    case Other = 'other';
}
