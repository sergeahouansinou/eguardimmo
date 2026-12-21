<?php

declare(strict_types=1);

namespace App\Modules\Listings\Support;

final class ListingPhotoRules
{
    public const string DISK = 'listing_photos';

    public const int MAX_PER_LISTING = 12;

    public const int MAX_BYTES = 5 * 1024 * 1024;

    public const int MIN_SIDE = 200;

    public const int MAX_SOURCE_SIDE = 8000;

    public const int MAX_SIDE = 2048;

    public const int PROCESSING_SLOTS = 2;

    public const int PROCESSING_LOCK_SECONDS = 30;

    public const array TYPES = ['image/jpeg', 'image/png', 'image/webp'];

    public static function processingLock(int $emplacement): string
    {
        return "listing-photo-processing:{$emplacement}";
    }

    public static function url(string $listingRef, string $photoId): string
    {
        return route('listings.photos.show', ['ref' => $listingRef, 'photo' => $photoId]);
    }
}
