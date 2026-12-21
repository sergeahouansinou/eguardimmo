<?php

declare(strict_types=1);

namespace App\Modules\Identity\Support;

use App\Modules\Identity\Enums\ErrorCode;
use GdImage;

/**
 * Réencode la photo envoyée : seuls les pixels sont conservés (ni EXIF, ni position GPS, ni octets ajoutés après l'image), réduits à 1024 px au plus.
 */
final class AvatarImage
{
    private const int MAX_PIXELS = 16_000_000;

    public static function normalize(string $chemin): string
    {
        $taille = @getimagesize($chemin);

        if ($taille === false || $taille[0] < 1 || $taille[1] < 1 || $taille[0] * $taille[1] > self::MAX_PIXELS) {
            throw ErrorCode::AvatarInvalid->problem();
        }

        $type = $taille[2];
        $image = match ($type) {
            IMAGETYPE_JPEG => @imagecreatefromjpeg($chemin),
            IMAGETYPE_PNG => @imagecreatefrompng($chemin),
            IMAGETYPE_WEBP => @imagecreatefromwebp($chemin),
            default => false,
        };

        if ($image === false) {
            throw ErrorCode::AvatarInvalid->problem();
        }

        if ($type === IMAGETYPE_JPEG) {
            $image = self::straighten($image, $chemin);
        }

        $image = self::shrink($image);
        imagealphablending($image, false);
        imagesavealpha($image, true);

        ob_start();
        $ecrit = match ($type) {
            IMAGETYPE_JPEG => imagejpeg($image, null, 88),
            IMAGETYPE_PNG => imagepng($image),
            default => imagewebp($image, null, 88),
        };
        $contenu = (string) ob_get_clean();

        if (! $ecrit || $contenu === '') {
            throw ErrorCode::AvatarInvalid->problem();
        }

        return $contenu;
    }

    private static function shrink(GdImage $image): GdImage
    {
        $largeur = imagesx($image);
        $hauteur = imagesy($image);
        $plusGrand = max($largeur, $hauteur);

        if ($plusGrand <= Avatar::MAX_SIDE) {
            return $image;
        }

        $echelle = Avatar::MAX_SIDE / $plusGrand;
        $reduite = imagescale($image, max(1, (int) round($largeur * $echelle)), max(1, (int) round($hauteur * $echelle)));

        return $reduite === false ? throw ErrorCode::AvatarInvalid->problem() : $reduite;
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
