<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

use App\Modules\Geography\Data\CityData;
use App\Modules\Listings\Enums\CancellationPolicy;
use App\Modules\Listings\Enums\ListingCategory;
use App\Modules\Listings\Enums\ListingKind;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Enums\PriceUnit;
use Carbon\CarbonImmutable;

final readonly class ListingViewData
{
    /**
     * @param  list<string>  $amenities
     * @param  list<string>  $missing  champs qui manquent pour publier
     * @param  list<ListingPhotoData>  $photos  triées par position
     * @param  array{lat: float, lng: float}|null  $location  position approximative d'épingle, jamais une coordonnée exacte
     */
    public function __construct(
        public string $id,
        public string $ref,
        public ListingKind $kind,
        public ListingCategory $category,
        public ?string $title,
        public ?string $description,
        public ?CityData $city,
        public ?string $neighbourhood,
        public ?int $priceMinor,
        public string $currency,
        public PriceUnit $priceUnit,
        public ?int $capacity,
        public ?int $areaM2,
        public ?int $rooms,
        public array $amenities,
        public int $minNights,
        public CancellationPolicy $cancellationPolicy,
        public ?int $depositMinor,
        public ListingStatus $status,
        public ?CarbonImmutable $publishedAt,
        public int $lockVersion,
        public ?string $unitId,
        public ?string $hostName,
        public array $missing,
        public int $favoritesCount = 0,
        public array $photos = [],
        public ?array $location = null,
        public ?string $agencyRef = null,
        public ?CarbonImmutable $favoritedAt = null,
    ) {}
}
