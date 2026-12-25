<?php

declare(strict_types=1);

namespace App\Modules\Listings\Support;

/**
 * WebM : les éléments `Tags` et le titre du segment deviennent des éléments `Void` de même taille.
 */
final class WebmScrubber
{
    private const int MAX_ELEMENTS = 500_000;

    private const int SEGMENT = 0x18538067;

    private const int INFO = 0x1549A966;

    private const int TAGS = 0x1254C367;

    private const int CLUSTER = 0x1F43B675;

    private const int TITLE = 0x7BA9;

    private const int CRC32 = 0xBF;

    /**
     * @param  resource  $flux
     */
    public static function scrub($flux, int $taille): void
    {
        foreach (self::elements($flux, 0, $taille) as [$id, $position, $contenu, $fin]) {
            if ($id === self::TAGS) {
                self::void($flux, $position, $fin);
            } elseif ($id === self::INFO) {
                self::info($flux, $contenu, $fin);
            }
        }
    }

    /**
     * La somme de contrôle de `Info` est retirée avec le titre : elle ne correspondrait plus.
     *
     * @param  resource  $flux
     */
    private static function info($flux, int $debut, int $fin): void
    {
        $enfants = iterator_to_array(self::elements($flux, $debut, $fin), false);

        if (! in_array(self::TITLE, array_column($enfants, 0), true)) {
            return;
        }

        foreach ($enfants as [$id, $position, , $limite]) {
            if ($id === self::TITLE || $id === self::CRC32) {
                self::void($flux, $position, $limite);
            }
        }
    }

    /**
     * Éléments d'une zone : identifiant, position, début du contenu, fin. Un segment ou un cluster est ouvert et ses enfants suivent : les
     * enregistreurs les écrivent avec une taille inconnue.
     *
     * @param  resource  $flux
     * @return iterable<array{int, int, int, int}>
     */
    private static function elements($flux, int $debut, int $fin): iterable
    {
        $position = $debut;

        for ($i = 0; $position < $fin; $i++) {
            fseek($flux, $position);
            $id = Ebml::vint($flux, true);
            $longueur = $id === null ? null : Ebml::vint($flux, false);

            if ($id === null || $longueur === null) {
                if (VideoScrubber::blank($flux, $position, $fin)) {
                    return;
                }

                VideoScrubber::refuse();
            }

            $contenu = (int) ftell($flux);
            $ouvrable = $id[0] === self::SEGMENT || $id[0] === self::CLUSTER;

            if ($i >= self::MAX_ELEMENTS || $contenu > $fin || ($longueur[1] ? ! $ouvrable : $longueur[0] > $fin - $contenu)) {
                VideoScrubber::refuse();
            }

            if ($longueur[1] || $id[0] === self::SEGMENT) {
                $position = $contenu;

                continue;
            }

            yield [$id[0], $position, $contenu, $contenu + $longueur[0]];

            $position = $contenu + $longueur[0];
        }
    }

    /**
     * @param  resource  $flux
     */
    private static function void($flux, int $position, int $fin): void
    {
        $total = $fin - $position;
        $entete = $total >= 9 ? "\xEC\x01".substr(pack('J', $total - 9), 1) : "\xEC".chr(0x80 | ($total - 2));

        VideoScrubber::write($flux, $position, $entete);
        VideoScrubber::zero($flux, $position + strlen($entete), $fin);
    }
}
