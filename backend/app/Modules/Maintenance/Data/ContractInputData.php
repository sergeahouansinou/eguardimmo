<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Data;

use App\Modules\Maintenance\Enums\ContractFrequency;
use Carbon\CarbonImmutable;

final readonly class ContractInputData
{
    public function __construct(
        public string $title,
        public ?string $description,
        public ?string $propertyId,
        public int $amountMinor,
        public ContractFrequency $frequency,
        public CarbonImmutable $startsOn,
        public ?CarbonImmutable $endsOn,
        public bool $autoRenew,
        public ?int $renewalNoticeDays,
        public ?string $contactName,
    ) {}
}
