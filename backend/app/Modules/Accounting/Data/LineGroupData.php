<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Data;

use Money\Money;

final readonly class LineGroupData
{
    /**
     * @param  Money  $debit  débits du tiers sur les lignes filtrées, toutes pages confondues
     * @param  Money  $opening  solde avant la période, sens normal du compte
     * @param  Money  $closing  solde à la fin de la période, sens normal du compte
     * @param  list<string>  $leaseIds
     * @param  list<string>  $unitIds
     */
    public function __construct(
        public ?string $partyId,
        public ?string $partyName,
        public int $lines,
        public Money $debit,
        public Money $credit,
        public Money $opening,
        public Money $closing,
        public array $leaseIds,
        public array $unitIds,
    ) {}
}
