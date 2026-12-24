<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Support;

use App\Modules\Inventory\Enums\ErrorCode;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Shared\Http\ApiProblem;

/**
 * Vérifie fournisseur, bien et lot auprès de leurs modules. Tout refus (inconnu, autre organisation, lot d'un autre bien) se
 * présente de la même façon, `inventory_link_invalid`, pour ne pas révéler l'existence d'un identifiant.
 */
final readonly class ItemLinks
{
    public function __construct(
        private PartyDirectory $parties,
        private UnitDirectory $lots,
    ) {}

    /**
     * @return array{property_id: string|null, unit_id: string|null}
     */
    public function place(?string $propertyId, ?string $unitId): array
    {
        try {
            if ($unitId !== null) {
                $lot = $this->lots->find($unitId);

                if ($propertyId !== null && $propertyId !== $lot->propertyId) {
                    throw ErrorCode::LinkInvalid->problem();
                }

                $propertyId = $lot->propertyId;
                $unitId = $lot->id;
            } elseif ($propertyId !== null) {
                $propertyId = $this->lots->findProperty($propertyId)->id;
            }
        } catch (ApiProblem $erreur) {
            throw $erreur->problemCode === ErrorCode::LinkInvalid->value ? $erreur : ErrorCode::LinkInvalid->problem();
        }

        return ['property_id' => $propertyId, 'unit_id' => $unitId];
    }

    public function supplier(string $partyId): void
    {
        try {
            $this->parties->find($partyId);
        } catch (ApiProblem) {
            throw ErrorCode::LinkInvalid->problem();
        }
    }
}
