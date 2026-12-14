<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Data;

use App\Modules\Organizations\Enums\ActivityGroup;
use App\Modules\Organizations\Enums\ActivityType;
use Carbon\CarbonImmutable;

final readonly class ActivityFilters
{
    public function __construct(
        public CarbonImmutable $from,
        public ?CarbonImmutable $to,
        public ?string $actorId = null,
        public ?ActivityType $type = null,
        public ?string $subjectType = null,
        public ?string $subjectId = null,
        public int $perPage = 25,
        public ?ActivityGroup $group = null,
        public ?string $search = null,
        public string $searchField = 'all',
        public ?string $objectType = null,
        public bool $oldestFirst = false,
    ) {}

    public function withoutGroup(): self
    {
        return new self($this->from, $this->to, $this->actorId, $this->type, $this->subjectType, $this->subjectId, $this->perPage, null, $this->search, $this->searchField, $this->objectType, $this->oldestFirst);
    }
}
