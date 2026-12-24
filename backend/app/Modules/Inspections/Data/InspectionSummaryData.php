<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Data;

use App\Modules\Inspections\Enums\InspectionKind;
use App\Modules\Inspections\Enums\InspectionPerformer;
use App\Modules\Inspections\Enums\InspectionStatus;

final readonly class InspectionSummaryData
{
    /**
     * @param  string  $performedOn  Y-m-d
     * @param  ?string  $publishedOn  Y-m-d
     * @param  int  $signatories  signataires qui ont signé, refus exclus
     */
    public function __construct(
        public string $id,
        public string $leaseId,
        public InspectionKind $kind,
        public string $performedOn,
        public InspectionPerformer $performedBy,
        public int $signatories,
        public ?string $publishedOn,
        public string $recordedByUserId,
        public string $reference,
        public InspectionStatus $status,
        public int $elementsCount,
        public ?bool $exitMatchesEntry,
    ) {}
}
