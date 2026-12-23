<?php

declare(strict_types=1);

namespace App\Modules\Identity\Data;

use App\Modules\Identity\Enums\AccountInvitationKind;
use Carbon\CarbonImmutable;

final readonly class AccountInvitationData
{
    public function __construct(
        public string $id,
        public AccountInvitationKind $kind,
        public string $organizationName,
        public ?string $inviterName,
        public ?string $role,
        public CarbonImmutable $expiresAt,
        public bool $expired,
    ) {}
}
