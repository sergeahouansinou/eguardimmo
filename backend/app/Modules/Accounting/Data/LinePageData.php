<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Data;

use Money\Money;

final readonly class LinePageData
{
    /**
     * @param  list<LineRowData>  $lines
     * @param  list<LineGroupData>  $groups  tiers présents sur la page, en grand livre seulement
     * @param  array<string, int>  $journalCounts  lignes par journal, filtre de journal ignoré
     */
    public function __construct(
        public array $lines,
        public array $groups,
        public int $total,
        public Money $debit,
        public Money $credit,
        public array $journalCounts,
        public int $page,
        public int $perPage,
    ) {}
}
