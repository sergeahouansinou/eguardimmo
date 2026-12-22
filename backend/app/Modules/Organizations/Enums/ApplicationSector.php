<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Enums;

enum ApplicationSector: string
{
    case RealEstate = 'real_estate';
    case InteriorDesign = 'interior_design';
    case Construction = 'construction';
    case Development = 'development';
    case Other = 'other';
}
