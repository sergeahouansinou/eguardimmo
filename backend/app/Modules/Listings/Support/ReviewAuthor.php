<?php

declare(strict_types=1);

namespace App\Modules\Listings\Support;

/**
 * Nom montré avec un avis public : prénom et initiale du nom, jamais le nom complet ni une adresse e-mail.
 */
final class ReviewAuthor
{
    public const string ANONYMOUS = 'Voyageur';

    public static function name(?string $fullName): string
    {
        $nom = trim((string) $fullName);

        if ($nom === '' || str_contains($nom, '@')) {
            return self::ANONYMOUS;
        }

        return RequesterName::of($nom);
    }
}
