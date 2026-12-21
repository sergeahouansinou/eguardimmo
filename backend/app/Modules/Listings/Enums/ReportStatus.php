<?php

declare(strict_types=1);

namespace App\Modules\Listings\Enums;

enum ReportStatus: string
{
    case Open = 'open';
    case Reviewed = 'reviewed';
    case Dismissed = 'dismissed';
}
