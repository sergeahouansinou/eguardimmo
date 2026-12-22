<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Http\Resources;

use App\Modules\Incidents\Data\IncidentViewData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property IncidentViewData $resource
 */
final class IncidentResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $i = $this->resource;

        return [
            'id' => $i->id,
            'status' => $i->status->value,
            'priority' => $i->priority->value,
            'description' => $i->description,
            'zone' => $i->zone,
            'element' => $i->element,
            'condition' => $i->condition?->value,
            'condition_note' => $i->conditionNote,
            'inspection_id' => $i->inspectionId,
            'inspection_element_id' => $i->inspectionElementId,
            'unit_id' => $i->unitId,
            'unit' => $i->unit === null ? null : ['id' => $i->unit->id, 'reference' => $i->unit->reference, 'property_name' => $i->unit->propertyName, 'city' => $i->unit->city],
            'lease_id' => $i->leaseId,
            'reporter' => $i->reporter === null ? null : ['id' => $i->reporter->id, 'name' => $i->reporter->name],
            'reported_on' => $i->reportedOn,
            'resolved_on' => $i->resolvedOn,
            'task_count' => $i->taskCount,
            'lock_version' => $i->lockVersion,
            'created_at' => $i->createdAt?->toIso8601String(),
        ];
    }
}
