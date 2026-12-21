<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Models\User;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;

final readonly class RemoveAvatar
{
    public function __construct(private RecordAudit $audit, private DiscardAvatarFile $purge) {}

    public function handle(User $user): User
    {
        $ancien = DB::transaction(function () use ($user): ?string {
            $compte = User::query()->whereKey($user->id)->lockForUpdate()->firstOrFail();
            $ancien = $compte->avatar_file_id;

            if ($ancien !== null) {
                $compte->forceFill(['avatar_file_id' => null])->save();
                $this->audit->handle('identity.avatar.removed', $compte->id);
            }

            return $ancien;
        });

        $this->purge->handle($ancien);

        return $user->refresh();
    }
}
