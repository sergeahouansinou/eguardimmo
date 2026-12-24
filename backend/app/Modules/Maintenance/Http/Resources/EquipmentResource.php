<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Resources;

use App\Modules\Maintenance\Data\EquipmentLookups;
use App\Modules\Maintenance\Models\Equipment;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * La liste porte les mêmes champs que la fiche, sans les interventions récentes.
 *
 * @property Equipment $resource
 */
final class EquipmentResource extends JsonResource
{
    public function __construct(Equipment $equipement, private readonly EquipmentLookups $noms, private readonly bool $fiche = false)
    {
        parent::__construct($equipement);
    }

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $e = $this->resource;
        $lot = $e->unit_id === null ? null : ($this->noms->units[$e->unit_id] ?? null);

        $donnees = [
            'id' => $e->id,
            'reference' => $e->reference,
            'name' => $e->name,
            'brand' => $e->brand,
            'model' => $e->model,
            'serial_number' => $e->serial_number,
            'category' => $e->category->value,
            'status' => $e->status->value,
            'property' => ['id' => $e->property_id, 'name' => $this->noms->properties[$e->property_id] ?? null],
            'unit' => $lot === null ? null : ['id' => $lot->id, 'reference' => $lot->reference, 'property_name' => $lot->propertyName],
            'installed_on' => $e->installed_on?->toDateString(),
            'warranty_ends_on' => $e->warranty_ends_on?->toDateString(),
            'last_maintenance_on' => $this->noms->lastMaintenance[$e->id] ?? null,
            'next_maintenance_on' => $this->noms->nextMaintenance[$e->id] ?? null,
            'notes' => $e->notes,
            'lock_version' => $e->lock_version,
            'created_at' => $e->created_at?->toIso8601String(),
        ];

        return $this->fiche ? [...$donnees, 'interventions' => $this->noms->interventions[$e->id] ?? []] : $donnees;
    }
}
