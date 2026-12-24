<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Enums;

enum SignatoryOutcome: string
{
    case Signed = 'signed';
    case Refused = 'refused';
}
