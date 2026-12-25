<?php

declare(strict_types=1);

namespace App\Modules\Listings\Support;

/**
 * Lecture des entiers de longueur variable des conteneurs EBML (WebM).
 */
final class Ebml
{
    public const int MAX_SIZE = 8;

    /**
     * Valeur, et vrai quand la taille est « inconnue » (tous les bits à un) ; un identifiant se lit marqueur compris.
     *
     * @param  resource  $flux
     * @return array{int, bool}|null
     */
    public static function vint($flux, bool $garderMarqueur): ?array
    {
        $premier = fread($flux, 1);

        if ($premier === false || $premier === '') {
            return null;
        }

        $octet = ord($premier);
        $longueur = 1;

        while ($longueur <= self::MAX_SIZE && ($octet & (0x80 >> ($longueur - 1))) === 0) {
            $longueur++;
        }

        if ($longueur > self::MAX_SIZE) {
            return null;
        }

        $reste = $longueur > 1 ? (string) fread($flux, $longueur - 1) : '';

        if (strlen($reste) !== $longueur - 1) {
            return null;
        }

        $valeur = $garderMarqueur ? $octet : $octet & (0xFF >> $longueur);
        $tousUn = ($octet & (0xFF >> $longueur)) === (0xFF >> $longueur);

        foreach (str_split($reste) as $caractere) {
            $valeur = ($valeur << 8) | ord($caractere);
            $tousUn = $tousUn && ord($caractere) === 0xFF;
        }

        return [$valeur, ! $garderMarqueur && $tousUn];
    }
}
