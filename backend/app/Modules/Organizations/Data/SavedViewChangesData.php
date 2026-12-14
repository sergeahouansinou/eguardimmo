<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Data;

final readonly class SavedViewChangesData
{
    /**
     * @param  array<string, string|int|bool|list<string|int>|null>|null  $filters
     */
    public function __construct(
        public ?string $name,
        public ?array $filters,
        public ?bool $isShared,
    ) {}
}
