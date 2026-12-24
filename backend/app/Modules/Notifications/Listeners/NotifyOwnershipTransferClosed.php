<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Listeners;

use App\Modules\Notifications\Actions\CreateNotifications;
use App\Modules\Notifications\Data\NotificationInput;
use App\Modules\Notifications\Enums\NotificationType;
use App\Modules\Notifications\Support\RetriesWithBackoff;
use App\Modules\Organizations\Enums\OwnershipTransferStatus;
use App\Modules\Organizations\Events\OwnershipTransferClosed;
use Illuminate\Contracts\Queue\ShouldQueue;

final class NotifyOwnershipTransferClosed implements ShouldQueue
{
    use RetriesWithBackoff;

    public function __construct(private readonly CreateNotifications $notifications) {}

    public function handle(OwnershipTransferClosed $e): void
    {
        [$type, $destinataire] = match ($e->outcome) {
            OwnershipTransferStatus::Accepted => [NotificationType::AccountOwnershipTransferAccepted, $e->ownerUserId],
            OwnershipTransferStatus::Refused => [NotificationType::AccountOwnershipTransferRefused, $e->ownerUserId],
            OwnershipTransferStatus::Expired => [NotificationType::AccountOwnershipTransferExpired, $e->ownerUserId],
            OwnershipTransferStatus::Cancelled => [NotificationType::AccountOwnershipTransferCancelled, $e->recipientUserId],
            OwnershipTransferStatus::Pending => [null, null],
        };

        if ($type === null || $destinataire === null) {
            return;
        }

        $this->notifications->handle(new NotificationInput(
            $type,
            null,
            "organizations:ownership_transfer:{$e->transferId}:{$e->outcome->value}",
            subjectId: $e->transferId,
            recipientId: $destinataire,
        ));
    }
}
