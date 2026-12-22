<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

final readonly class VideoCommentPageData
{
    /**
     * @param  list<VideoCommentData>  $items
     */
    public function __construct(
        public array $items,
        public bool $hasMore,
        public ?string $nextCursor,
        public int $total,
    ) {}
}
