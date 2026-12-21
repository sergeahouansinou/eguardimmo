<?php

declare(strict_types=1);

namespace App\Modules\Listings\Support;

/**
 * Nom montré à l'agence : prénom et initiale du nom, jamais le nom complet ni une coordonnée.
 */
final class RequesterName
{
    public const string DELETED = 'Compte supprimé';

    public static function of(?string $fullName): string
    {
        $parts = preg_split('/\s+/u', trim((string) $fullName), -1, PREG_SPLIT_NO_EMPTY);

        if ($parts === false || $parts === []) {
            return self::DELETED;
        }

        if (count($parts) === 1) {
            return $parts[0];
        }

        return $parts[0].' '.mb_strtoupper(mb_substr($parts[count($parts) - 1], 0, 1)).'.';
    }
}
