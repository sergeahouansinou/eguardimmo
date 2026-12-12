<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Data;

use App\Modules\Recovery\Enums\ActType;
use App\Modules\Recovery\Enums\CaseStatus;
use Money\Money;

final readonly class AgedBalanceRowData
{
    /**
     * @param  array<string, Money>  $buckets  reste dû par tranche d'ancienneté
     */
    public function __construct(
        public string $partyId,
        public ?string $partyName,
        public string $leaseId,
        public string $leaseReference,
        public ?string $unitId,
        public ?string $unitReference,
        public ?string $propertyId,
        public ?string $propertyName,
        public ?string $mandantPartyId,
        public ?string $mandantName,
        public Money $outstanding,
        public array $buckets,
        public int $items,
        public string $oldestDueDate,
        public ?string $lastPaymentOn,
        public ?string $caseId,
        public ?string $caseNumber,
        public ?CaseStatus $caseStatus,
        public ?ActType $lastActType,
        public ?string $lastActOn,
    ) {}
}
