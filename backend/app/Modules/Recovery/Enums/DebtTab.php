<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Enums;

enum DebtTab: string
{
    case Current = 'current';
    case Plan = 'plan';
    case Procedure = 'procedure';
    case Settled = 'settled';
}
