<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

use App\Modules\Listings\Enums\LeadStatus;
use Carbon\CarbonImmutable;

final readonly class VisitHistoryEntryData
{
    public function __construct(
        public string $id,
        public LeadStatus $status,
        public string $requestedSlot,
        public ?string $message,
        public ?CarbonImmutable $createdAt,
        public ?CarbonImmutable $answeredAt,
        public ?ListingViewData $listing,
    ) {}
}
