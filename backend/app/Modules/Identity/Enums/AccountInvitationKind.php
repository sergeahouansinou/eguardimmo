<?php

declare(strict_types=1);

namespace App\Modules\Identity\Enums;

enum AccountInvitationKind: string
{
    case Tenant = 'tenant';
    case Owner = 'owner';
}
