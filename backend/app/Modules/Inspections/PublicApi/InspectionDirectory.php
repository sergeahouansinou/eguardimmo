<?php

declare(strict_types=1);

namespace App\Modules\Inspections\PublicApi;

use App\Modules\Inspections\Data\InspectionSummaryData;
use App\Modules\Inspections\Queries\InspectionSummaries;

/**
 * États des lieux de l'organisation courante, sans le nom des signataires ni le fichier.
 */
final readonly class InspectionDirectory
{
    public function __construct(private InspectionSummaries $resumes) {}

    /**
     * Du plus récent au plus ancien, en une requête.
     *
     * @return list<InspectionSummaryData>
     */
    public function all(): array
    {
        return $this->resumes->all();
    }
}
