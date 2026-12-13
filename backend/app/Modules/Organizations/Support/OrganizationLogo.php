<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Support;

final class OrganizationLogo
{
    public const int MAX_BYTES = 2 * 1024 * 1024;

    public const int MAX_SIDE = 2000;

    public const array TYPES = ['image/jpeg', 'image/png', 'image/webp'];

    /**
     * Chemin relatif à l'API ; l'identifiant du fichier sert de version, pour qu'un nouveau logo ne soit jamais masqué par le cache.
     */
    public static function url(string $organizationId, ?string $fileId): ?string
    {
        if ($fileId === null) {
            return null;
        }

        return route('organizations.logo.show', ['organization' => $organizationId, 'v' => $fileId], false);
    }
}
