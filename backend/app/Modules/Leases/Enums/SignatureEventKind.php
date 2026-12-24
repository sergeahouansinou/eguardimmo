<?php

declare(strict_types=1);

namespace App\Modules\Leases\Enums;

enum SignatureEventKind: string
{
    case Sent = 'sent';
    case Viewed = 'viewed';
    case Signed = 'signed';
    case Refused = 'refused';
    case Cancelled = 'cancelled';
    case Expired = 'expired';
    case Superseded = 'superseded';
}
