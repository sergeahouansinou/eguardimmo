<?php

declare(strict_types=1);

namespace App\Modules\Planning\Data;

use App\Modules\Planning\Enums\UnavailabilityType;
use Carbon\CarbonInterface;

final readonly class UnavailabilityViewData
{
    public function __construct(
        public string $id,
        public UnavailabilityType $type,
        public string $startOn,
        public string $endOn,
        public int $days,
        public ?string $reason,
        public PersonData $collaborator,
        public ?PersonData $approvedBy,
        public ?CarbonInterface $approvedAt,
        public PersonData $createdBy,
        public ?CarbonInterface $createdAt,
    ) {}

    public function isApproved(): bool
    {
        return $this->approvedAt !== null;
    }
}
