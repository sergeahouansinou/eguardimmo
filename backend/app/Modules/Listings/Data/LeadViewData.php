<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

use App\Modules\Listings\Enums\LeadSource;
use App\Modules\Listings\Enums\LeadStatus;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Enums\PriceUnit;
use Carbon\CarbonInterface;

final readonly class LeadViewData
{
    public function __construct(
        public string $id,
        public LeadStatus $status,
        public LeadSource $source,
        public string $listingId,
        public string $listingRef,
        public ?string $listingTitle,
        public ListingStatus $listingStatus,
        public ?string $listingCity,
        public ?int $listingPriceMinor,
        public string $listingCurrency,
        public PriceUnit $listingPriceUnit,
        public string $requestedSlot,
        public ?string $message,
        public ?CarbonInterface $createdAt,
        public ?CarbonInterface $answeredAt,
        public ?string $eventId,
        public string $requesterName,
        public ?string $requesterEmail,
        public ?string $requesterPhone,
    ) {}
}
