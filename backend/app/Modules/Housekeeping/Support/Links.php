<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Support;

use App\Modules\Housekeeping\Enums\ErrorCode;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Shared\Http\ApiProblem;

/**
 * Vérifie le bien et le lot auprès de Properties. Tout refus (inconnu, autre organisation, archivé, lot d'un autre bien) se présente
 * de la même façon, `housekeeping_link_invalid`, pour ne pas révéler l'existence d'un identifiant.
 */
final readonly class Links
{
    public function __construct(private UnitDirectory $lots) {}

    public function assert(string $propertyId, ?string $unitId): void
    {
        try {
            if ($this->lots->findProperty($propertyId)->isArchived) {
                throw ErrorCode::LinkInvalid->problem();
            }

            if ($unitId === null) {
                return;
            }

            $lot = $this->lots->find($unitId);

            if ($lot->propertyId !== $propertyId || $lot->isArchived) {
                throw ErrorCode::LinkInvalid->problem();
            }
        } catch (ApiProblem $e) {
            throw $e->problemCode === ErrorCode::LinkInvalid->value ? $e : ErrorCode::LinkInvalid->problem();
        }
    }
}
