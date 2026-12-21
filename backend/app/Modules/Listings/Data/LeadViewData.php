<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

use App\Modules\Listings\Enums\LeadStatus;
use Carbon\CarbonInterface;

final readonly class LeadViewData
{
    public function __construct(
        public string $id,
        public LeadStatus $status,
        public string $listingId,
        public string $listingRef,
        public ?string $listingTitle,
        public string $requestedSlot,
        public ?string $message,
        public ?CarbonInterface $createdAt,
        public ?CarbonInterface $answeredAt,
        public ?string $eventId,
        public string $requesterName,
    ) {}
}
