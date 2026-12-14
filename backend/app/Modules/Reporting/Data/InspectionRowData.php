<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

use App\Modules\Inspections\Data\InspectionSummaryData;

final readonly class InspectionRowData
{
    public function __construct(
        public InspectionSummaryData $inspection,
        public LeaseCardData $lease,
        public ?string $recordedBy,
    ) {}
}
