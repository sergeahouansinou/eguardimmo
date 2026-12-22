<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

final readonly class VideoPageData
{
    /**
     * @param  list<VideoViewData>  $items
     */
    public function __construct(
        public array $items,
        public bool $hasMore,
        public ?string $nextCursor,
    ) {}
}
