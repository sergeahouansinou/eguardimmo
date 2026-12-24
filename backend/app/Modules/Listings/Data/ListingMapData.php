<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

final readonly class ListingMapData
{
    /**
     * @param  list<ListingViewData>  $items
     */
    public function __construct(
        public array $items,
        public int $total,
        public bool $truncated,
    ) {}
}
