<?php

declare(strict_types=1);

namespace App\Modules\Planning\Data;

final readonly class TaskPageData
{
    /**
     * @param  list<TaskViewData>  $items
     * @param  array{mine: int, team: int, overdue: int, done: int, open: int}  $tabs
     * @param  array{page: int, per_page: int, total: int, last_page: int}|null  $numbered
     */
    public function __construct(
        public array $items,
        public bool $hasMore,
        public ?string $nextCursor,
        public array $tabs,
        public ?array $numbered = null,
    ) {}
}
