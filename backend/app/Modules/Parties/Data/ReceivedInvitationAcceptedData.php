<?php

declare(strict_types=1);

namespace App\Modules\Parties\Data;

use App\Modules\Parties\Enums\ReceivedInvitationKind;

final readonly class ReceivedInvitationAcceptedData
{
    public function __construct(
        public ReceivedInvitationKind $kind,
        public ?string $organizationId,
        public ?string $role,
    ) {}
}
