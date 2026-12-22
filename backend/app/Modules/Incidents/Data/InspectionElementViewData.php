<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Data;

final readonly class InspectionElementViewData
{
    public function __construct(
        public InspectionElementData $element,
        public ?UnitSummaryData $unit,
    ) {}
}
