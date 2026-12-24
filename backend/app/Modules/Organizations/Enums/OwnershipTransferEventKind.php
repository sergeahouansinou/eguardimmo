<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Enums;

enum OwnershipTransferEventKind: string
{
    case Initiated = 'initiated';
    case Accepted = 'accepted';
    case Refused = 'refused';
    case Cancelled = 'cancelled';
    case Expired = 'expired';
}
