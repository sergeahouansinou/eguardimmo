<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Data;

use App\Modules\Rent\Data\PayerStandingData;
use Money\Money;

final readonly class DebtorLeaseData
{
    /**
     * @param  array<string, array{rent: Money, charges: Money}>  $components  par échéance due
     * @param  list<array{party_id: string, name: string|null, ends_on: string|null}>|null  $guarantors  null quand le rôle ne les voit pas
     * @param  string|null  $insuredUntil  Y-m-d
     * @param  list<TimelineEntryData>  $timeline
     */
    public function __construct(
        public DebtRowData $row,
        public PayerStandingData $standing,
        public array $components,
        public Money $depositHeld,
        public ?array $guarantors,
        public ?string $insuredUntil,
        public array $timeline,
    ) {}
}
