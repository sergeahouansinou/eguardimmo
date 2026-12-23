<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Data;

use App\Modules\Organizations\Enums\MemberRole;

final readonly class MembershipJoinedData
{
    public function __construct(
        public string $organizationId,
        public MemberRole $role,
    ) {}
}
