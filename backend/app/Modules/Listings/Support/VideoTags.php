<?php

declare(strict_types=1);

namespace App\Modules\Listings\Support;

use App\Modules\Listings\Enums\ListingCategory;
use App\Modules\Listings\Enums\ListingKind;

/**
 * Mots-clics dérivés de l'annonce, jamais saisis : durée du séjour, type de bien, surface et chambres.
 */
final class VideoTags
{
    /**
     * @return list<string>
     */
    public static function of(ListingKind $kind, ListingCategory $category, ?int $areaM2, ?int $rooms): array
    {
        $tags = [
            $kind === ListingKind::LongTerm ? '#longuedurée' : '#courtedurée',
            match ($category) {
                ListingCategory::Studio => '#studio',
                ListingCategory::Apartment => '#appartement',
                ListingCategory::House => '#maison',
                ListingCategory::Shared => '#colocation',
            },
        ];

        if ($areaM2 !== null && $areaM2 > 0) {
            $tags[] = "#{$areaM2}m2";
        }

        if ($rooms !== null && $rooms > 0 && $category !== ListingCategory::Studio) {
            $tags[] = "#{$rooms}ch";
        }

        return $tags;
    }
}
