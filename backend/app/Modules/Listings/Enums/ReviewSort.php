<?php

declare(strict_types=1);

namespace App\Modules\Listings\Enums;

enum ReviewSort: string
{
    case Recent = 'recent';
    case Top = 'top';
}
