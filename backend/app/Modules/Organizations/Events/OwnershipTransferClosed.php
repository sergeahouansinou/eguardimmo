<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Events;

use App\Modules\Organizations\Enums\OwnershipTransferStatus;
use Illuminate\Contracts\Events\ShouldDispatchAfterCommit;
use Illuminate\Foundation\Events\Dispatchable;

final readonly class OwnershipTransferClosed implements ShouldDispatchAfterCommit
{
    use Dispatchable;

    public function __construct(public string $transferId, public string $organizationId, public string $ownerUserId, public string $recipientUserId, public OwnershipTransferStatus $outcome) {}
}
