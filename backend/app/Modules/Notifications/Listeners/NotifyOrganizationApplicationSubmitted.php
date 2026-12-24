<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Listeners;

use App\Modules\Notifications\Actions\CreateNotifications;
use App\Modules\Notifications\Data\NotificationInput;
use App\Modules\Notifications\Enums\NotificationType;
use App\Modules\Notifications\Support\RetriesWithBackoff;
use App\Modules\Organizations\Events\OrganizationApplicationSubmitted;
use Illuminate\Contracts\Queue\ShouldQueue;

final class NotifyOrganizationApplicationSubmitted implements ShouldQueue
{
    use RetriesWithBackoff;

    public function __construct(private readonly CreateNotifications $notifications) {}

    public function handle(OrganizationApplicationSubmitted $e): void
    {
        $this->notifications->handle(new NotificationInput(
            NotificationType::AccountProApplicationReceived,
            null,
            "organizations:application:{$e->applicationId}:".($e->resubmission ? 'resubmitted:'.now()->format('YmdHis') : 'received'),
            subjectId: $e->applicationId,
            recipientId: $e->userId,
        ));
    }
}
