<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Support\Avatar;
use Illuminate\Support\Facades\Storage;
use Throwable;

final readonly class DiscardAvatarFile
{
    /**
     * La photo est déjà remplacée ou retirée quand l'effacement échoue : l'échec est signalé, le fichier orphelin reste à purger.
     */
    public function handle(?string $fileId): void
    {
        if ($fileId === null) {
            return;
        }

        try {
            Storage::disk(Avatar::DISK)->delete($fileId);
        } catch (Throwable $erreur) {
            report($erreur);
        }
    }
}
