<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Data;

final readonly class PersonData
{
    public function __construct(
        public string $id,
        public string $name,
    ) {}
}
