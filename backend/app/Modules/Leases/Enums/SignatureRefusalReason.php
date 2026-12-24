<?php

declare(strict_types=1);

namespace App\Modules\Leases\Enums;

enum SignatureRefusalReason: string
{
    case RentOrCharges = 'rent_or_charges';
    case Clauses = 'clauses';
    case Other = 'other';
}
