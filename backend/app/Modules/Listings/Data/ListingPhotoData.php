<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

final readonly class ListingPhotoData
{
    public function __construct(
        public string $id,
        public string $listingRef,
        public int $position,
    ) {}
}
