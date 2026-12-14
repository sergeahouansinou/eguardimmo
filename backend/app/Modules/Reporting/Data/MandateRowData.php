<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

use App\Modules\Mandates\Data\MandateRecordData;
use App\Modules\Parties\Data\PartyContactCardData;
use Money\Money;

final readonly class MandateRowData
{
    /**
     * @param  string  $state  `active`, `to_renew`, `suspended`, `notice`, `draft` ou `ended`
     * @param  list<AgencyUnitData>  $units
     * @param  array<string, mixed>|null  $fee
     */
    public function __construct(
        public MandateRecordData $mandate,
        public string $state,
        public PartyContactCardData $mandant,
        public array $units,
        public Money $monthlyRent,
        public ?array $fee,
        public ?int $payoutDay,
        public string $endDate,
    ) {}
}
