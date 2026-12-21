<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

final readonly class ReviewPageData
{
    /**
     * @param  list<ReviewViewData>  $items
     */
    public function __construct(
        public array $items,
        public ?string $nextCursor,
        public ReviewSummaryData $summary,
    ) {}
}
