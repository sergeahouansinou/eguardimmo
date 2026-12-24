<?php

declare(strict_types=1);

namespace App\Modules\Parties\Listeners;

use App\Modules\Identity\Events\AccountDeleted;
use App\Modules\Parties\Models\InvitationDismissal;
use Illuminate\Contracts\Queue\ShouldQueue;

final class PurgeInvitationDismissalsOfDeletedAccount implements ShouldQueue
{
    public int $tries = 5;

    public function handle(AccountDeleted $evenement): void
    {
        InvitationDismissal::query()->where('user_id', $evenement->userId)->delete();
    }
}
