<?php

declare(strict_types=1);

namespace App\Modules\Planning\Data;

use App\Modules\Planning\Enums\TaskPriority;
use App\Modules\Planning\Enums\TaskStatus;
use App\Modules\Planning\Enums\TaskTab;

final readonly class TaskFilters
{
    /**
     * @param  ?int  $page  pagination numérotée ; null garde la pagination par curseur
     */
    public function __construct(
        public string $viewerUserId,
        public ?TaskStatus $status,
        public ?string $assigneeUserId,
        public ?string $propertyId,
        public ?string $unitId,
        public ?string $dueFrom,
        public ?string $dueTo,
        public bool $overdue,
        public ?TaskPriority $priority,
        public ?TaskTab $tab,
        public ?string $search,
        public string $searchIn,
        public ?int $page,
        public int $perPage,
        public bool $withCancelled = false,
    ) {}
}
