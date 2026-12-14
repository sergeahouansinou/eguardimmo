<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

use App\Modules\Parties\Data\PartyContactCardData;

final readonly class TenantRowData
{
    /**
     * @param  'up_to_date'|'unpaid'|'notice'|'upcoming'|'former'|'without_lease'  $state
     * @param  ?LeaseCardData  $lease  bail en cours, à défaut le dernier
     * @param  list<string>  $leaseIds
     * @param  list<string>  $followUps  `payment_plan`, `procedure`
     */
    public function __construct(
        public PartyContactCardData $party,
        public ?LeaseCardData $lease,
        public array $leaseIds,
        public ?string $since,
        public string $state,
        public ?AgencyDebtData $debt,
        public array $followUps,
    ) {}
}
