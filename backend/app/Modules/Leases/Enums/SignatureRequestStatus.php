<?php

declare(strict_types=1);

namespace App\Modules\Leases\Enums;

enum SignatureRequestStatus: string
{
    case Pending = 'pending';
    case Signed = 'signed';
    case Refused = 'refused';
    case Cancelled = 'cancelled';
    case Expired = 'expired';
    case Superseded = 'superseded';

    public function isOpen(): bool
    {
        return $this === self::Pending;
    }
}
