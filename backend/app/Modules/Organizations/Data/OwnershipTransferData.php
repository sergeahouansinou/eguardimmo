<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Data;

use App\Modules\Organizations\Enums\OwnershipTransferStatus;
use Carbon\CarbonImmutable;

final readonly class OwnershipTransferData
{
    public function __construct(
        public string $id,
        public string $organizationId,
        public string $organizationName,
        public ?string $organizationLogoUrl,
        public string $fromUserId,
        public string $fromName,
        public string $fromEmail,
        public string $toUserId,
        public string $toName,
        public string $toEmail,
        public OwnershipTransferStatus $status,
        public ?string $reason,
        public ?string $refusalReason,
        public CarbonImmutable $initiatedAt,
        public CarbonImmutable $expiresAt,
        public ?CarbonImmutable $respondedAt,
    ) {}
}
