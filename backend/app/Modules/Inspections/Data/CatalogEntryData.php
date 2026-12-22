<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Data;

use App\Modules\Inspections\Enums\CatalogKind;

final readonly class CatalogEntryData
{
    public function __construct(
        public string $id,
        public CatalogKind $kind,
        public string $name,
        public ?int $floor,
        public bool $system,
    ) {}
}
