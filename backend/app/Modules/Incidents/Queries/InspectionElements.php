<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Queries;

use App\Modules\Incidents\Contracts\InspectionElementSource;
use App\Modules\Incidents\Data\InspectionElementViewData;
use App\Modules\Incidents\Support\IncidentViews;
use App\Modules\Properties\PublicApi\UnitDirectory;

final readonly class InspectionElements
{
    public function __construct(
        private InspectionElementSource $source,
        private UnitDirectory $lots,
    ) {}

    /**
     * @return list<InspectionElementViewData>
     */
    public function list(?string $unitId, int $limit): array
    {
        $elements = $this->source->list($unitId, $limit);

        if ($elements === []) {
            return [];
        }

        $lots = $this->lots->findMany(array_values(array_unique(array_map(fn ($e): string => $e->unitId, $elements))));

        return array_map(fn ($e): InspectionElementViewData => new InspectionElementViewData(
            $e,
            isset($lots[$e->unitId]) ? IncidentViews::unit($lots[$e->unitId]) : null,
        ), $elements);
    }
}
