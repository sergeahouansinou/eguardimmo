<?php

declare(strict_types=1);

namespace App\Modules\Parties\Enums;

enum ReceivedInvitationKind: string
{
    case Team = 'team';
    case Owner = 'owner';
    case Tenant = 'tenant';
}
