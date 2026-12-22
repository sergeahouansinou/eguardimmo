<?php

declare(strict_types=1);

namespace App\Modules\Listings\Support;

/**
 * Neutralise sur place les métadonnées d'un MP4 ou d'un QuickTime (position GPS, appareil, titre) : les atomes `udta` et `meta` du
 * `moov` et de ses pistes deviennent des atomes `free` de même taille, donc aucun décalage ne change et la lecture reste intacte.
 * Les autres conteneurs sont laissés tels quels.
 */
final class VideoScrubber
{
    private const int MAX_ENTRIES = 256;

    private const array STRIPPED = ['udta', 'meta'];

    public static function scrub(string $chemin, string $type): void
    {
        if ($type === 'video/webm') {
            return;
        }

        $flux = @fopen($chemin, 'r+b');

        if ($flux === false) {
            return;
        }

        try {
            $taille = (int) (fstat($flux)['size'] ?? 0);

            foreach (self::boxes($flux, 0, $taille) as [$atome, $position, $fin, $entete]) {
                if ($atome === 'moov') {
                    self::clean($flux, $position + $entete, $fin, true);
                }
            }
        } finally {
            fclose($flux);
        }
    }

    /**
     * @param  resource  $flux
     */
    private static function clean($flux, int $debut, int $fin, bool $descendre): void
    {
        foreach (self::boxes($flux, $debut, $fin) as [$type, $position, $limite, $entete]) {
            if (in_array($type, self::STRIPPED, true)) {
                fseek($flux, $position + 4);
                fwrite($flux, 'free');
            } elseif ($descendre && $type === 'trak') {
                self::clean($flux, $position + $entete, $limite, false);
            }
        }
    }

    /**
     * Atomes enfants d'une zone : type, position de l'atome, fin de l'atome, taille de l'en-tête.
     *
     * @param  resource  $flux
     * @return list<array{string, int, int, int}>
     */
    private static function boxes($flux, int $debut, int $fin): array
    {
        $atomes = [];
        $position = $debut;

        for ($i = 0; $i < self::MAX_ENTRIES && $position + 8 <= $fin; $i++) {
            fseek($flux, $position);
            $brut = (string) fread($flux, 16);

            if (strlen($brut) < 8) {
                break;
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

            if ($longueur < $entete || $position + $longueur > $fin) {
                break;
            }

            $atomes[] = [$champs['type'], $position, $position + $longueur, $entete];
            $position += $longueur;
        }

        return $atomes;
    }
}
