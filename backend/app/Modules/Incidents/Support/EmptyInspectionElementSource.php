<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Support;

use App\Modules\Incidents\Contracts\InspectionElementSource;

/**
 * Le registre des éléments d'état des lieux n'existe pas encore : la source reste vide jusqu'à son raccordement (ADR 0062).
 */
final class EmptyInspectionElementSource implements InspectionElementSource
{
    public function list(?string $unitId, int $limit): array
    {
        return [];
    }
}
