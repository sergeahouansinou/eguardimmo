<?php

declare(strict_types=1);

namespace App\Modules\Listings\Enums;

enum VideoStatus: string
{
    case Published = 'published';
    case Removed = 'removed';
}
