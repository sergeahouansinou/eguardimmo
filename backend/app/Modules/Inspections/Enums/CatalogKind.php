<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Enums;

enum CatalogKind: string
{
    case Zone = 'zone';
    case Type = 'type';
}
