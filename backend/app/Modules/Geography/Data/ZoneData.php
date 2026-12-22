<?php

declare(strict_types=1);

namespace App\Modules\Geography\Data;

final readonly class ZoneData
{
    public function __construct(
        public string $slug,
        public string $name,
    ) {}
}
