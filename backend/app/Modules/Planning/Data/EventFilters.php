<?php

declare(strict_types=1);

namespace App\Modules\Planning\Data;

use App\Modules\Planning\Enums\EventKind;
use App\Modules\Planning\Enums\VisitStatus;

final readonly class EventFilters
{
    public function __construct(
        public ?EventKind $kind,
        public ?string $collaboratorUserId,
        public ?string $propertyId,
        public ?string $unitId,
        public ?string $search,
        public string $searchIn,
        public ?VisitStatus $visitStatus = null,
    ) {}
}
