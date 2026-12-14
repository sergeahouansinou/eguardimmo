<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Data;

use Money\Money;

final readonly class DebtorAccountData
{
    /**
     * @param  string|null  $since  Y-m-d, entrée dans le plus ancien bail
     * @param  list<DebtorLeaseData>  $leases
     */
    public function __construct(
        public string $partyId,
        public ?string $partyName,
        public bool $hasAccount,
        public ?string $since,
        public Money $balanceDue,
        public array $leases,
    ) {}
}
