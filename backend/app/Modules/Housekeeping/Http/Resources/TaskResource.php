<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Http\Resources;

use App\Modules\Housekeeping\Data\ChecklistItemData;
use App\Modules\Housekeeping\Data\TaskViewData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * `assignee.active` faux marque un ex-membre. `items` n'est servi que par la fiche : la liste ne porte que les compteurs.
 *
 * @property TaskViewData $resource
 */
final class TaskResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $t = $this->resource;

        return [
            'id' => $t->id,
            'reference' => $t->reference,
            'status' => $t->status->value,
            'cleaning_type' => $t->cleaningType->value,
            'priority' => $t->priority->value,
            'scheduled_on' => $t->scheduledOn,
            'property' => ['id' => $t->propertyId, 'name' => $t->propertyName, 'city' => $t->propertyCity],
            'unit' => $t->unitId === null ? null : ['id' => $t->unitId, 'reference' => $t->unitReference],
            'assignee' => $t->assigneeUserId === null ? null : ['user_id' => $t->assigneeUserId, 'name' => $t->assigneeName, 'active' => $t->assigneeActive],
            'assigned_at' => $t->assignedAt?->toIso8601String(),
            'started_at' => $t->startedAt?->toIso8601String(),
            'completed_at' => $t->completedAt?->toIso8601String(),
            'inspected_at' => $t->inspectedAt?->toIso8601String(),
            'inspected_by' => $t->inspectedByUserId === null ? null : ['user_id' => $t->inspectedByUserId, 'name' => $t->inspectedByName],
            'duration_minutes' => $t->durationMinutes,
            'notes' => $t->notes,
            'checklist' => ['done' => $t->checklistDone, 'total' => $t->checklistTotal],
            'items' => $t->items === null ? null : array_map(fn (ChecklistItemData $i): array => ['id' => $i->id, 'label' => $i->label, 'done' => $i->done], $t->items),
            'created_by_user_id' => $t->createdByUserId,
        ];
    }
}
