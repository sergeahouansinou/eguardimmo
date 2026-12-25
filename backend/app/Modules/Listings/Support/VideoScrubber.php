<?php

declare(strict_types=1);

namespace App\Modules\Listings\Support;

use App\Modules\Listings\Enums\VideoErrorCode;

/**
 * Efface sur place les métadonnées d'une vidéo (position GPS, appareil, titre) sans changer aucune taille ni aucun décalage. Un fichier
 * qu'on ne peut pas parcourir en entier est refusé. MP4 et QuickTime : les atomes `udta`, `meta` et `uuid` deviennent des atomes `free`
 * remplis de zéros. WebM : voir WebmScrubber.
 */
final class VideoScrubber
{
    private const int MAX_BOXES = 100_000;

    private const int BLOC = 65_536;

    // `free` et `skip` compris : un ancien passage renommait les atomes en `free` sans en effacer le contenu.
    private const array STRIPPED = ['udta', 'meta', 'uuid', 'free', 'skip'];

    private const array CONTENEURS = ['' => 'moov', 'moov' => 'trak', 'trak' => 'mdia'];

    public static function scrub(string $chemin, string $type): void
    {
        $flux = @fopen($chemin, 'r+b');

        if ($flux === false) {
            self::refuse();
        }

        try {
            $taille = (int) (fstat($flux)['size'] ?? 0);

            if ($type === 'video/webm') {
                WebmScrubber::scrub($flux, $taille);
            } else {
                self::clean($flux, 0, $taille, '');
            }

            if (! fflush($flux)) {
                self::refuse();
            }
        } finally {
            fclose($flux);
        }
    }

    public static function refuse(): never
    {
        throw VideoErrorCode::VideoMetadataUnremovable->problem();
    }

    /**
     * @param  resource  $flux
     */
    public static function write($flux, int $position, string $octets): void
    {
        if (fseek($flux, $position) !== 0 || fwrite($flux, $octets) !== strlen($octets)) {
            self::refuse();
        }
    }

    /**
     * @param  resource  $flux
     */
    public static function zero($flux, int $debut, int $fin): void
    {
        for ($position = $debut; $position < $fin; $position += self::BLOC) {
            self::write($flux, $position, str_repeat("\0", min(self::BLOC, $fin - $position)));
        }
    }

    /**
     * Vrai si la zone ne contient que du remplissage nul.
     *
     * @param  resource  $flux
     */
    public static function blank($flux, int $debut, int $fin): bool
    {
        fseek($flux, $debut);
        $octets = (string) fread($flux, min(self::BLOC, max(1, $fin - $debut)));

        return $fin - $debut <= self::BLOC && trim($octets, "\0") === '';
    }

    /**
     * @param  resource  $flux
     */
    private static function clean($flux, int $debut, int $fin, string $parent): void
    {
        $position = $debut;

        for ($i = 0; $position + 8 <= $fin; $i++) {
            if ($i >= self::MAX_BOXES) {
                self::refuse();
            }

            fseek($flux, $position);
            $brut = (string) fread($flux, 16);

            if (strlen($brut) < 8) {
                self::refuse();
            }

            /** @var array{size: int, type: string} $champs */
            $champs = unpack('Nsize/a4type', $brut);
            $longueur = $champs['size'];
            $entete = 8;

            if ($longueur === 1 && strlen($brut) === 16) {
                /** @var array{size: int} $grand */
                $grand = unpack('J1size', substr($brut, 8, 8));
                $longueur = $grand['size'];
                $entete = 16;
            } elseif ($longueur === 0) {
                $longueur = $fin - $position;
            }

            if ($longueur < $entete || $longueur > $fin - $position) {
                self::refuse();
            }

            $atome = $champs['type'];

            if (in_array($atome, self::STRIPPED, true)) {
                self::write($flux, $position + 4, 'free');
                self::zero($flux, $position + $entete, $position + $longueur);
            } elseif ($atome === 'cmov') {
                self::refuse();
            } elseif ($atome === (self::CONTENEURS[$parent] ?? null)) {
                self::clean($flux, $position + $entete, $position + $longueur, $atome);
            }

            $position += $longueur;
        }

        if ($position < $fin && ! self::blank($flux, $position, $fin)) {
            self::refuse();
        }
    }
}
