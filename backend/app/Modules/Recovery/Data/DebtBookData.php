<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Data;

use Money\Money;

final readonly class DebtBookData
{
    /**
     * @param  list<DebtLineData>  $lines  une par bail et locataire qui doit une somme échue
     * @param  list<Receivable>  $overdue  toutes les créances échues, sans locataire comprises
     */
    public function __construct(
        public array $lines,
        public array $overdue,
        public Money $total,
        public int $unassignedItems,
        public Money $unassignedOutstanding,
    ) {}
}
