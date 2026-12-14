<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Events;

use Illuminate\Contracts\Events\ShouldDispatchAfterCommit;
use Illuminate\Foundation\Events\Dispatchable;

/**
 * Relance de l'agence à un locataire sur les sommes échues d'un bail ; `dueDate` (Y-m-d) est la plus ancienne.
 */
final readonly class RecoveryReminderRequested implements ShouldDispatchAfterCommit
{
    use Dispatchable;

    public function __construct(
        public string $reminderId,
        public string $organizationId,
        public string $leaseId,
        public string $partyId,
        public string $dueDate,
    ) {}
}
