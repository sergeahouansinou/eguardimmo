<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

use Money\Money;

final readonly class LeaseDetailData
{
    /**
     * @param  list<string>  $linkedPartyIds  locataires disposant d'un espace locataire
     * @param  array{total: int, paid: int, settled_on: array<string, string>}  $installments
     * @param  array{documents: int, inspections: int}  $counts
     */
    public function __construct(
        public LeaseCardData $lease,
        public array $linkedPartyIds,
        public ?Money $depositHeld,
        public array $installments,
        public array $counts,
    ) {}
}
