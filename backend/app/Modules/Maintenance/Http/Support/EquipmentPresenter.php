<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Support;

use App\Modules\Maintenance\Http\Resources\EquipmentResource;
use App\Modules\Maintenance\Queries\Equipments;

final readonly class EquipmentPresenter
{
    public function __construct(private Equipments $equipements) {}

    /**
     * Fiche relue après une écriture : la réponse reflète l'état validé, pas l'objet en mémoire de l'Action.
     */
    public function show(string $id): EquipmentResource
    {
        $equipement = $this->equipements->get($id);

        return new EquipmentResource($equipement, $this->equipements->lookups([$equipement], withInterventions: true), true);
    }
}
