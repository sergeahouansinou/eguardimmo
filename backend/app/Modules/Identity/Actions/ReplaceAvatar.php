<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Identity\Support\Avatar;
use App\Modules\Identity\Support\AvatarImage;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Throwable;

final readonly class ReplaceAvatar
{
    public function __construct(private RecordAudit $audit, private DiscardAvatarFile $purge) {}

    /**
     * Nom du fichier régénéré, stockage privé hors racine web ; l'ancienne photo n'est effacée qu'une fois la nouvelle enregistrée.
     */
    public function handle(User $user, string $chemin): User
    {
        $contenu = AvatarImage::normalize($chemin);
        $nouveau = (string) Str::uuid7();
        Storage::disk(Avatar::DISK)->put($nouveau, $contenu);

        try {
            $ancien = DB::transaction(function () use ($user, $nouveau): ?string {
                $compte = User::query()->whereKey($user->id)->lockForUpdate()->firstOrFail();
                $ancien = $compte->avatar_file_id;
                $compte->forceFill(['avatar_file_id' => $nouveau])->save();
                $this->audit->handle('identity.avatar.updated', $compte->id, ['replaced' => $ancien !== null]);

                return $ancien;
            });
        } catch (Throwable $erreur) {
            $this->purge->handle($nouveau);

            throw $erreur;
        }

        $this->purge->handle($ancien);

        return $user->refresh();
    }
}
