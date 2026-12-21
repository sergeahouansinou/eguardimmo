<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Enums;

enum AttestationType: string
{
    case Rent = 'rent';
    case Residence = 'residence';
}
