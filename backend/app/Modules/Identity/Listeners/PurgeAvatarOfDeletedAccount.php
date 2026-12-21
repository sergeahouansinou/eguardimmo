<?php

declare(strict_types=1);

namespace App\Modules\Identity\Listeners;

use App\Modules\Identity\Actions\DiscardAvatarFile;
use App\Modules\Identity\Events\AccountDeleted;
use App\Modules\Identity\Models\User;
use App\Shared\Audit\RecordAudit;
use Illuminate\Contracts\Queue\ShouldQueue;

/**
 * La photo est une donnée personnelle que le compte supprimé n'a plus à garder (le journal d'activité en garde la trace).
 */
final class PurgeAvatarOfDeletedAccount implements ShouldQueue
{
    public int $tries = 5;

    public function __construct(private readonly DiscardAvatarFile $purge, private readonly RecordAudit $audit) {}

    public function handle(AccountDeleted $evenement): void
    {
        $compte = User::withTrashed()->find($evenement->userId);

        if ($compte === null || $compte->avatar_file_id === null) {
            return;
        }

        $fichier = $compte->avatar_file_id;
        User::withTrashed()->whereKey($compte->id)->update(['avatar_file_id' => null]);
        $this->audit->handle('identity.avatar.removed', $compte->id, ['reason' => 'account_deleted']);
        $this->purge->handle($fichier);
    }
}
