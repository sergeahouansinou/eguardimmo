<?php

declare(strict_types=1);

namespace App\Modules\Planning\Data;

/**
 * @template T
 */
final readonly class PageInfoData
{
    /**
     * @param  list<T>  $items
     */
    public function __construct(
        public array $items,
        public bool $hasMore,
        public ?string $nextCursor,
    ) {}
}
