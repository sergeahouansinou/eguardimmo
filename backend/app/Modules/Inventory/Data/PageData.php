<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Data;

final readonly class PageData
{
    /**
     * @param  list<ItemViewData|MovementViewData>  $rows
     * @param  array{page: int, per_page: int, total: int, last_page: int}  $meta
     */
    public function __construct(
        public array $rows,
        public array $meta,
    ) {}
}
