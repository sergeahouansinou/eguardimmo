<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

use App\Modules\Inspections\Data\InspectionSummaryData;

final readonly class NoticeRowData
{
    /**
     * @param  'to_validate'|'acknowledged'|'in_progress'|'done'  $state
     */
    public function __construct(
        public string $id,
        public LeaseCardData $lease,
        public ?string $requestId,
        public string $state,
        public ?string $receivedOn,
        public ?string $departureOn,
        public ?string $givenBy,
        public ?string $reasonKey,
        public ?int $noticeMonths,
        public ?InspectionSummaryData $exitInspection,
        public ?string $submittedBy,
    ) {}
}
