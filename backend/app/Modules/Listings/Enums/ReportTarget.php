<?php

declare(strict_types=1);

namespace App\Modules\Listings\Enums;

enum ReportTarget: string
{
    case Listing = 'listing';
    case Agency = 'agency';
}
