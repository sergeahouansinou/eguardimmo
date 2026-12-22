<?php

declare(strict_types=1);

namespace App\Modules\Listings\Support;

/**
 * Auteur d'un commentaire : même nom abrégé que pour un avis, avec ses initiales pour la pastille.
 */
final class VideoAuthor
{
    /**
     * @return array{name: string, initials: string}
     */
    public static function of(?string $fullName): array
    {
        $nom = ReviewAuthor::name($fullName);
        $mots = preg_split('/[\s.]+/u', $nom, -1, PREG_SPLIT_NO_EMPTY) ?: [$nom];
        $initiales = mb_strtoupper(mb_substr($mots[0], 0, 1).(count($mots) > 1 ? mb_substr($mots[count($mots) - 1], 0, 1) : ''));

        return ['name' => $nom, 'initials' => $initiales];
    }
}
