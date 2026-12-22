<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Contracts;

use App\Modules\Incidents\Data\InspectionElementData;

/**
 * Éléments d'état des lieux proposables à la création d'un incident. L'organisation courante est supposée posée.
 */
interface InspectionElementSource
{
    /**
     * @return list<InspectionElementData>
     */
    public function list(?string $unitId, int $limit): array;
}
