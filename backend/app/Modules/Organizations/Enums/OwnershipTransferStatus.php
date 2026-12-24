<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Enums;

enum OwnershipTransferStatus: string
{
    case Pending = 'pending';
    case Accepted = 'accepted';
    case Refused = 'refused';
    case Cancelled = 'cancelled';
    case Expired = 'expired';
}
