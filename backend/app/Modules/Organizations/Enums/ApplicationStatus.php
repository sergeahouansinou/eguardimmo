<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Enums;

enum ApplicationStatus: string
{
    case Pending = 'pending';
    case Rejected = 'rejected';
    case Approved = 'approved';
}
