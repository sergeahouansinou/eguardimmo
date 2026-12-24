<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Data;

use App\Modules\Housekeeping\Enums\RoomCondition;
use Carbon\CarbonInterface;

final readonly class RoomViewData
{
    public function __construct(
        public string $unitId,
        public string $reference,
        public string $propertyId,
        public string $propertyName,
        public RoomCondition $condition,
        public ?string $note,
        public ?CarbonInterface $lastCleanedAt,
    ) {}
}
