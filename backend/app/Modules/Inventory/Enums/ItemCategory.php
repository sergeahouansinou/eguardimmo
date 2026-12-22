<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Enums;

enum ItemCategory: string
{
    case Cleaning = 'cleaning';
    case Linen = 'linen';
    case Toilet = 'toilet';
    case Kitchen = 'kitchen';
    case Office = 'office';
    case Tools = 'tools';
    case Electronics = 'electronics';
    case Furniture = 'furniture';
    case Safety = 'safety';
    case Other = 'other';
}
