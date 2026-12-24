<?php

declare(strict_types=1);

namespace App\Modules\Planning\Data;

use App\Modules\Planning\Enums\UnavailabilityType;

final readonly class NewUnavailabilityData
{
    public function __construct(
        public string $userId,
        public UnavailabilityType $type,
        public string $startOn,
        public string $endOn,
        public ?string $reason,
    ) {}
}
