<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Listeners;

use App\Modules\Leases\Events\LeaseSignatureRequested;
use App\Modules\Notifications\Actions\CreateNotifications;
use App\Modules\Notifications\Data\NotificationInput;
use App\Modules\Notifications\Enums\NotificationType;
use App\Modules\Notifications\Support\RetriesWithBackoff;
use Illuminate\Contracts\Queue\ShouldQueue;

final class NotifyLeaseSignatureRequested implements ShouldQueue
{
    use RetriesWithBackoff;

    public function __construct(private readonly CreateNotifications $notifications) {}

    public function handle(LeaseSignatureRequested $evenement): void
    {
        $this->notifications->handle(new NotificationInput(
            NotificationType::TenantLeaseSignatureRequested,
            $evenement->organizationId,
            "lease_signature:{$evenement->requestId}:requested",
            leaseId: $evenement->leaseId,
            subjectId: $evenement->requestId,
            partyId: $evenement->partyId,
        ));
    }
}
