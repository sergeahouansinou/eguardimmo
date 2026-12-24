<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Listeners;

use App\Modules\Leases\Events\LeaseSignatureSigned;
use App\Modules\Notifications\Actions\CreateNotifications;
use App\Modules\Notifications\Data\NotificationInput;
use App\Modules\Notifications\Enums\NotificationType;
use App\Modules\Notifications\Support\RetriesWithBackoff;
use Illuminate\Contracts\Queue\ShouldQueue;

final class NotifyLeaseSignatureSigned implements ShouldQueue
{
    use RetriesWithBackoff;

    public function __construct(private readonly CreateNotifications $notifications) {}

    public function handle(LeaseSignatureSigned $evenement): void
    {
        $this->notifications->handle(new NotificationInput(
            NotificationType::LeasesSignatureSigned,
            $evenement->organizationId,
            "lease_signature:{$evenement->requestId}:signed",
            leaseId: $evenement->leaseId,
            subjectId: $evenement->requestId,
        ));
    }
}
