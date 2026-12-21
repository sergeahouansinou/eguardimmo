<?php

declare(strict_types=1);

namespace App\Modules\Listings\Support;

use App\Modules\Listings\Enums\ErrorCode;
use GdImage;

/**
 * Réencode la photo envoyée : seuls les pixels sont conservés (ni EXIF, ni position GPS, ni octets ajoutés après l'image), réduits à 2048 px au plus avant d'être pivotés selon l'EXIF, pour que la rotation travaille sur la petite image.
 */
final class ListingPhotoImage
{
    private const int MAX_PIXELS = 16_000_000;

    public static function normalize(string $chemin): string
    {
        $taille = @getimagesize($chemin);

        if ($taille === false || $taille[0] < 1 || $taille[1] < 1 || $taille[0] * $taille[1] > self::MAX_PIXELS) {
            throw ErrorCode::PhotoInvalid->problem();
        }

        $type = $taille[2];
        $image = match ($type) {
            IMAGETYPE_JPEG => @imagecreatefromjpeg($chemin),
            IMAGETYPE_PNG => @imagecreatefrompng($chemin),
            IMAGETYPE_WEBP => @imagecreatefromwebp($chemin),
            default => false,
        };

        if ($image === false) {
            throw ErrorCode::PhotoInvalid->problem();
        }

        $image = self::shrink($image);

        if ($type === IMAGETYPE_JPEG) {
            $image = self::straighten($image, $chemin);
        }

        imagealphablending($image, false);
        imagesavealpha($image, true);

        ob_start();
        $ecrit = match ($type) {
            IMAGETYPE_JPEG => imagejpeg($image, null, 85),
            IMAGETYPE_PNG => imagepng($image),
            default => imagewebp($image, null, 85),
        };
        $contenu = (string) ob_get_clean();

        if (! $ecrit || $contenu === '') {
            throw ErrorCode::PhotoInvalid->problem();
        }

        return $contenu;
    }

    private static function shrink(GdImage $image): GdImage
    {
        $largeur = imagesx($image);
        $hauteur = imagesy($image);
        $plusGrand = max($largeur, $hauteur);

        if ($plusGrand <= ListingPhotoRules::MAX_SIDE) {
            return $image;
        }

        $echelle = ListingPhotoRules::MAX_SIDE / $plusGrand;
        $reduite = imagescale($image, max(1, (int) round($largeur * $echelle)), max(1, (int) round($hauteur * $echelle)));

        return $reduite === false ? throw ErrorCode::PhotoInvalid->problem() : $reduite;
    }

    private static function straighten(GdImage $image, string $chemin): GdImage
    {
        $exif = function_exists('exif_read_data') ? @exif_read_data($chemin) : false;
        $orientation = is_array($exif) ? (int) ($exif['Orientation'] ?? 1) : 1;
        $angle = match ($orientation) {
            3 => 180,
            6 => -90,
            8 => 90,
            default => 0,
        };

        return $angle === 0 ? $image : (imagerotate($image, $angle, 0) ?: $image);
    }
}
