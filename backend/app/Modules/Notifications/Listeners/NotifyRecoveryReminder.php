<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Listeners;

use App\Modules\Notifications\Actions\CreateNotifications;
use App\Modules\Notifications\Data\NotificationInput;
use App\Modules\Notifications\Enums\NotificationType;
use App\Modules\Notifications\Support\RetriesWithBackoff;
use App\Modules\Recovery\Events\RecoveryReminderRequested;
use Illuminate\Contracts\Queue\ShouldQueue;

final class NotifyRecoveryReminder implements ShouldQueue
{
    use RetriesWithBackoff;

    public function __construct(private readonly CreateNotifications $notifications) {}

    public function handle(RecoveryReminderRequested $evenement): void
    {
        $this->notifications->handle(new NotificationInput(
            NotificationType::TenantReminderRentUnpaid,
            $evenement->organizationId,
            "recovery_reminder:{$evenement->reminderId}",
            ['date' => $evenement->dueDate],
            $evenement->leaseId,
            partyId: $evenement->partyId,
        ));
    }
}
