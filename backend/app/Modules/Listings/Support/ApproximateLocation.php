<?php

declare(strict_types=1);

namespace App\Modules\Listings\Support;

/**
 * Position d'épingle d'une annonce : le centre de sa ville décalé d'au plus 600 m, de façon déterministe (HMAC de la référence publique sous une clé dérivée de APP_KEY).
 * Aucune coordonnée exacte n'existe côté serveur ; changer APP_KEY déplace les épingles sans rien révéler.
 */
final class ApproximateLocation
{
    public const int MAX_OFFSET_METERS = 600;

    public const float MARGIN_DEGREES = 0.01;

    private const float METERS_PER_DEGREE = 111320.0;

    /**
     * @return array{lat: float, lng: float}
     */
    public static function of(float $latitude, float $longitude, string $ref): array
    {
        $cle = hash_hmac('sha256', 'listing-approximate-location', (string) config('app.key'), true);
        $empreinte = bin2hex(hash_hmac('sha256', $ref, $cle, true));

        $angle = hexdec(substr($empreinte, 0, 8)) / 4294967295 * 2 * M_PI;
        $rayon = self::MAX_OFFSET_METERS * sqrt(hexdec(substr($empreinte, 8, 8)) / 4294967295);

        $decalageLatitude = $rayon * cos($angle) / self::METERS_PER_DEGREE;
        $decalageLongitude = $rayon * sin($angle) / (self::METERS_PER_DEGREE * max(cos(deg2rad($latitude)), 0.01));

        return [
            'lat' => round($latitude + $decalageLatitude, 5),
            'lng' => round($longitude + $decalageLongitude, 5),
        ];
    }
}
