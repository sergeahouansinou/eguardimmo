<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Data;

use App\Modules\Organizations\Enums\MemberRole;
use Carbon\CarbonImmutable;

final readonly class ReceivedMemberInvitationData
{
    public function __construct(
        public string $id,
        public string $organizationId,
        public string $organizationName,
        public ?string $inviterName,
        public MemberRole $role,
        public string $scopeLabel,
        public ?string $message,
        public CarbonImmutable $expiresAt,
        public bool $expired,
        public bool $requiresTwoFactor,
    ) {}
}
