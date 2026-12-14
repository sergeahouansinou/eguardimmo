<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Data;

use Money\Money;

final readonly class DebtPageData
{
    /**
     * @param  list<DebtRowData>  $rows  page demandée
     * @param  list<DebtRowData>  $current  toutes les dettes en cours, sans filtre
     * @param  array<string, int>  $tabs
     */
    public function __construct(
        public array $rows,
        public int $matching,
        public Money $matchingOutstanding,
        public array $current,
        public DebtBookData $book,
        public array $tabs,
        public int $page,
        public int $perPage,
    ) {}
}
