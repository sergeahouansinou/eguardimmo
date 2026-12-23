<?php

declare(strict_types=1);

namespace App\Modules\Parties\Data;

use App\Modules\Parties\Enums\ReceivedInvitationKind;
use Carbon\CarbonImmutable;

final readonly class ReceivedInvitationData
{
    public function __construct(
        public string $id,
        public ReceivedInvitationKind $kind,
        public string $organizationName,
        public ?string $inviterName,
        public ?string $role,
        public string $scopeLabel,
        public ?string $message,
        public CarbonImmutable $expiresAt,
        public bool $expired,
        public bool $requiresTwoFactor,
    ) {}
}
