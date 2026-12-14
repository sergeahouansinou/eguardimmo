<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

final readonly class DocumentRegisterFilters
{
    public function __construct(
        public ?string $search,
        public string $searchIn,
        public string $view,
        public ?string $kind,
        public ?string $subjectType,
        public ?string $subjectId,
        public ?string $filedFrom,
        public ?string $filedTo,
        public ?string $sharing,
        public string $sort,
        public bool $descending,
        public int $page,
        public int $perPage,
    ) {}
}
