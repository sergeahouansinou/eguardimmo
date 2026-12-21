<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

final readonly class ReviewSummaryData
{
    /**
     * @param  array<int, int>  $distribution  nombre d'avis par note, de 5 à 1
     */
    public function __construct(
        public ?float $average,
        public int $count,
        public array $distribution,
    ) {}
}
