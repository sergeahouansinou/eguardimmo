<?php

declare(strict_types=1);

namespace App\Modules\Listings\Enums;

enum VideoReportReason: string
{
    case Inappropriate = 'inappropriate';
    case Spam = 'spam';
    case Copyright = 'copyright';
    case Violence = 'violence';
    case Other = 'other';
}
