<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

use App\Modules\Listings\Enums\ListingKind;
use App\Modules\Listings\Enums\PriceUnit;

final readonly class VideoViewData
{
    /**
     * @param  list<string>  $tags
     */
    public function __construct(
        public string $ref,
        public ?string $agencyRef,
        public ?string $agencyName,
        public string $listingRef,
        public ?string $listingTitle,
        public ?string $cityName,
        public ?int $priceMinor,
        public string $currency,
        public PriceUnit $priceUnit,
        public ListingKind $kind,
        public ?string $caption,
        public array $tags,
        public bool $hasPoster,
        public int $durationSeconds,
        public int $likes,
        public int $comments,
        public int $saves,
        public int $shares,
        public bool $liked,
        public bool $saved,
        public bool $mine,
    ) {}
}
