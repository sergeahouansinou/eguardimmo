<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

use App\Modules\Listings\Enums\LeadSource;

final readonly class NewLeadData
{
    public function __construct(
        public string $listingId,
        public string $name,
        public string $email,
        public ?string $phone,
        public LeadSource $source,
        public string $requestedSlot,
        public ?string $message,
        public string $createdBy,
    ) {}
}
