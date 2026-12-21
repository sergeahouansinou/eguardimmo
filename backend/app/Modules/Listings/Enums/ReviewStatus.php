<?php

declare(strict_types=1);

namespace App\Modules\Listings\Enums;

enum ReviewStatus: string
{
    case Pending = 'pending';
    case Published = 'published';
    case Rejected = 'rejected';
}
