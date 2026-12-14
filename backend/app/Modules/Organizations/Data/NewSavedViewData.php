<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Data;

use App\Modules\Organizations\Enums\SavedViewScreen;

final readonly class NewSavedViewData
{
    /**
     * @param  array<string, string|int|bool|list<string|int>|null>  $filters
     */
    public function __construct(
        public SavedViewScreen $screen,
        public string $name,
        public array $filters,
        public bool $isShared,
    ) {}
}
