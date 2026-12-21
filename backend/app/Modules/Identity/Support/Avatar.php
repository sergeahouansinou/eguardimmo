<?php

declare(strict_types=1);

namespace App\Modules\Identity\Support;

final class Avatar
{
    public const string DISK = 'avatars';

    public const int MAX_BYTES = 2 * 1024 * 1024;

    public const int MAX_SIDE = 1024;

    public const int MAX_SOURCE_SIDE = 4096;

    public const array TYPES = ['image/jpeg', 'image/png', 'image/webp'];

    /**
     * Chemin relatif à l'API ; l'identifiant du fichier sert de version, pour qu'une nouvelle photo ne soit jamais masquée par le cache.
     */
    public static function url(?string $fileId): ?string
    {
        return $fileId === null ? null : route('identity.avatar.show', ['v' => $fileId], false);
    }
}
