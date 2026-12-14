<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

/**
 * @template TRow
 */
final readonly class AgencyPageData
{
    /**
     * @param  list<TRow>  $rows
     * @param  array<string, int|string>  $meta
     * @param  array<string, int>  $counts
     * @param  array<string, mixed>  $kpis
     * @param  array<string, mixed>  $facets
     */
    public function __construct(
        public array $rows,
        public array $meta,
        public array $counts,
        public array $kpis,
        public array $facets,
    ) {}
}
