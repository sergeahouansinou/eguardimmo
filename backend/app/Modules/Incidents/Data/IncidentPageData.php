<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Data;

final readonly class IncidentPageData
{
    /**
     * @param  list<IncidentViewData>  $items
     * @param  array{pending: int, in_progress: int, resolved: int, ignored: int, cancelled: int, total: int}  $counts
     */
    public function __construct(
        public array $items,
        public bool $hasMore,
        public ?string $nextCursor,
        public array $counts,
    ) {}
}
