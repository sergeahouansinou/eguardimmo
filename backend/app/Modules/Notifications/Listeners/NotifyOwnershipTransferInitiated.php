<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Listeners;

use App\Modules\Notifications\Actions\CreateNotifications;
use App\Modules\Notifications\Data\NotificationInput;
use App\Modules\Notifications\Enums\NotificationType;
use App\Modules\Notifications\Support\RetriesWithBackoff;
use App\Modules\Organizations\Events\OwnershipTransferInitiated;
use Illuminate\Contracts\Queue\ShouldQueue;

final class NotifyOwnershipTransferInitiated implements ShouldQueue
{
    use RetriesWithBackoff;

    public function __construct(private readonly CreateNotifications $notifications) {}

    public function handle(OwnershipTransferInitiated $e): void
    {
        $this->notifications->handle(new NotificationInput(
            NotificationType::AccountOwnershipTransferRequested,
            null,
            "organizations:ownership_transfer:{$e->transferId}:requested",
            subjectId: $e->transferId,
            recipientId: $e->recipientUserId,
        ));
    }
}
