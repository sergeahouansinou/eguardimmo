<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

final readonly class AgencyZoneData
{
    public function __construct(
        public string $slug,
        public string $name,
        public int $count,
    ) {}
}
