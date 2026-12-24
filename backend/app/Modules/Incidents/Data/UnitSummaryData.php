<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Data;

final readonly class UnitSummaryData
{
    public function __construct(
        public string $id,
        public string $reference,
        public string $propertyName,
        public string $city,
    ) {}
}
