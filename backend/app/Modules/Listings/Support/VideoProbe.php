<?php

declare(strict_types=1);

namespace App\Modules\Listings\Support;

/**
 * Durée lue dans l'en-tête du conteneur, sans outil externe : atome `mvhd` de MP4 et QuickTime, éléments `Info` de WebM. Null quand l'en-tête
 * ne la donne pas (WebM enregistré en direct) : l'appelant décide alors s'il se fie à la durée déclarée.
 */
final class VideoProbe
{
    private const int MAX_ENTRIES = 64;

    private const int MAX_EBML_SIZE = 8;

    public static function duration(string $chemin, string $type): ?int
    {
        $flux = @fopen($chemin, 'rb');

        if ($flux === false) {
            return null;
        }

        try {
            $taille = (int) (fstat($flux)['size'] ?? 0);
            $secondes = $type === 'video/webm' ? self::webm($flux, $taille) : self::mp4($flux, $taille);
        } finally {
            fclose($flux);
        }

        return $secondes === null || $secondes <= 0 ? null : max(1, (int) ceil($secondes));
    }

    /**
     * @param  resource  $flux
     */
    private static function mp4($flux, int $taille): ?float
    {
        $moov = self::findBox($flux, 0, $taille, 'moov');

        if ($moov === null) {
            return null;
        }

        $mvhd = self::findBox($flux, $moov[0], $moov[1], 'mvhd');

        if ($mvhd === null || $mvhd[1] - $mvhd[0] < 20) {
            return null;
        }

        fseek($flux, $mvhd[0]);
        $version = ord((string) fread($flux, 1));
        fseek($flux, $mvhd[0] + 4 + ($version === 1 ? 16 : 8));
        $echelle = self::uint($flux, 4);
        $duree = self::uint($flux, $version === 1 ? 8 : 4);

        return $echelle === null || $duree === null || $echelle === 0 ? null : $duree / $echelle;
    }

    /**
     * Premier atome de ce type entre deux positions : début et fin de son contenu.
     *
     * @param  resource  $flux
     * @return array{int, int}|null
     */
    private static function findBox($flux, int $debut, int $fin, string $type): ?array
    {
        $position = $debut;

        for ($i = 0; $i < self::MAX_ENTRIES && $position + 8 <= $fin; $i++) {
            fseek($flux, $position);
            $brut = (string) fread($flux, 8);

            if (strlen($brut) < 8) {
                return null;
            }

            /** @var array{size: int, type: string} $champs */
            $champs = unpack('Nsize/a4type', $brut);
            $longueur = $champs['size'];
            $tailleEntete = 8;

            if ($longueur === 1) {
                $longueur = self::uint($flux, 8) ?? 0;
                $tailleEntete = 16;
            } elseif ($longueur === 0) {
                $longueur = $fin - $position;
            }

            if ($longueur < $tailleEntete || $position + $longueur > $fin) {
                return null;
            }

            if ($champs['type'] === $type) {
                return [$position + $tailleEntete, $position + $longueur];
            }

            $position += $longueur;
        }

        return null;
    }

    /**
     * @param  resource  $flux
     */
    private static function webm($flux, int $taille): ?float
    {
        $segment = self::findElement($flux, 0, $taille, 0x18538067);
        $info = $segment === null ? null : self::findElement($flux, $segment[0], $segment[1], 0x1549A966);

        if ($info === null) {
            return null;
        }

        $echelle = self::findElement($flux, $info[0], $info[1], 0x2AD7B1);
        $duree = self::findElement($flux, $info[0], $info[1], 0x4489);

        if ($duree === null || ! in_array($duree[1] - $duree[0], [4, 8], true)) {
            return null;
        }

        fseek($flux, $duree[0]);
        $octets = (string) fread($flux, $duree[1] - $duree[0]);
        $valeur = strlen($octets) === 4 ? unpack('Gv', $octets) : unpack('Ev', $octets);
        $ticks = is_array($valeur) ? (float) $valeur['v'] : 0.0;

        if ($echelle !== null && $echelle[1] - $echelle[0] >= 1 && $echelle[1] - $echelle[0] <= self::MAX_EBML_SIZE) {
            fseek($flux, $echelle[0]);
            $nanos = self::uint($flux, $echelle[1] - $echelle[0]) ?? 1_000_000;
        } else {
            $nanos = 1_000_000;
        }

        return is_finite($ticks) ? $ticks * $nanos / 1_000_000_000 : null;
    }

    /**
     * Élément EBML d'identifiant donné parmi les enfants d'une zone ; l'identifiant est comparé marqueur compris.
     *
     * @param  resource  $flux
     * @return array{int, int}|null
     */
    private static function findElement($flux, int $debut, int $fin, int $identifiant): ?array
    {
        $position = $debut;

        for ($i = 0; $i < self::MAX_ENTRIES && $position < $fin; $i++) {
            fseek($flux, $position);
            $id = self::vint($flux, true);
            $longueur = self::vint($flux, false);

            if ($id === null || $longueur === null) {
                return null;
            }

            $contenu = (int) ftell($flux);
            $finElement = $longueur[1] ? $fin : $contenu + $longueur[0];

            if ($finElement > $fin || $finElement < $contenu) {
                return null;
            }

            if ($id[0] === $identifiant) {
                return [$contenu, $finElement];
            }

            if ($longueur[1]) {
                return null;
            }

            $position = $finElement;
        }

        return null;
    }

    /**
     * Entier de longueur variable EBML : valeur, et vrai quand la taille est « inconnue » (tous les bits à un).
     *
     * @param  resource  $flux
     * @return array{int, bool}|null
     */
    private static function vint($flux, bool $garderMarqueur): ?array
    {
        $premier = fread($flux, 1);

        if ($premier === false || $premier === '') {
            return null;
        }

        $octet = ord($premier);
        $longueur = 1;

        while ($longueur <= self::MAX_EBML_SIZE && ($octet & (0x80 >> ($longueur - 1))) === 0) {
            $longueur++;
        }

        if ($longueur > self::MAX_EBML_SIZE) {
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

    /**
     * @param  resource  $flux
     */
    private static function uint($flux, int $octets): ?int
    {
        if ($octets < 1 || $octets > 8) {
            return null;
        }

        $lus = (string) fread($flux, $octets);

        if (strlen($lus) !== $octets) {
            return null;
        }

        $valeur = 0;

        foreach (str_split($lus) as $caractere) {
            $valeur = ($valeur << 8) | ord($caractere);
        }

        return $valeur < 0 ? null : $valeur;
    }
}
