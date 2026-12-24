<?php

declare(strict_types=1);

namespace App\Modules\Identity\Enums;

enum PasswordCheck: string
{
    case Valid = 'valid';
    case Invalid = 'invalid';
    case NotSet = 'not_set';
}
