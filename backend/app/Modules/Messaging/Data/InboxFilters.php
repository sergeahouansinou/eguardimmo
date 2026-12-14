<?php

declare(strict_types=1);

namespace App\Modules\Messaging\Data;

final readonly class InboxFilters
{
    public function __construct(
        public string $tab,
        public ?string $search,
        public ?string $mandantPartyId,
        public int $page,
        public int $perPage,
    ) {}
}
