<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Data;

use App\Modules\Properties\Data\UnitData;

final readonly class DebtRowData
{
    /**
     * @param  string|null  $lastPaymentOn  Y-m-d
     */
    public function __construct(
        public DebtLineData $line,
        public ?string $partyName,
        public string $leaseReference,
        public ?UnitData $unit,
        public ?string $mandantPartyId,
        public ?string $mandantName,
        public ?string $lastPaymentOn,
        public bool $hasAccount,
        public FollowUpData $followUp,
    ) {}
}
