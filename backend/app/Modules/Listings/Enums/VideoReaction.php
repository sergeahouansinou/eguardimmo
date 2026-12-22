<?php

declare(strict_types=1);

namespace App\Modules\Listings\Enums;

enum VideoReaction: string
{
    case Like = 'like';
    case Save = 'save';
}
