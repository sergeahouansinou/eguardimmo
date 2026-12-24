<?php

declare(strict_types=1);

namespace App\Modules\Listings\Support;

/**
 * Curseur de la liste des agences : la clé de tri de la dernière agence servie, en base64 URL.
 */
final class AgencyCursor
{
    public static function encode(string $cleDeTri): string
    {
        return rtrim(strtr(base64_encode($cleDeTri), '+/', '-_'), '=');
    }

    public static function decode(string $curseur): ?string
    {
        if (preg_match('/^[A-Za-z0-9_-]{1,300}$/D', $curseur) !== 1) {
            return null;
        }

        $brut = base64_decode(strtr($curseur, '-_', '+/'), true);

        if ($brut === false || ! mb_check_encoding($brut, 'UTF-8') || preg_match('/[\p{Cc}\p{Cf}]/u', $brut) === 1 || ! str_contains($brut, '|')) {
            return null;
        }

        return $brut;
    }
}
