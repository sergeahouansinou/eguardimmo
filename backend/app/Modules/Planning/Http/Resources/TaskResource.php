<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Resources;

use App\Modules\Planning\Data\TaskViewData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Le responsable se désigne par son identifiant : `assignee_active` faux marque un ex-membre, à afficher « inactif » jusqu'à réassignation.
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
            'title' => $t->title,
            'due_on' => $t->dueOn,
            'status' => $t->status->value,
            'is_overdue' => $t->isOverdue,
            'assignee_user_id' => $t->assigneeUserId,
            'assignee_active' => $t->assigneeActive,
            'assignee' => $t->assigneeUserId === null ? null : ['user_id' => $t->assigneeUserId, 'name' => $t->assigneeName, 'role' => $t->assigneeRole],
            'priority' => $t->priority->value,
            'done_at' => $t->doneAt?->toIso8601String(),
            'done_by_user_id' => $t->doneByUserId,
            'done_by' => $t->doneByUserId === null ? null : ['user_id' => $t->doneByUserId, 'name' => $t->doneByName],
            'remind_days_before' => $t->remindDaysBefore,
            'property_id' => $t->propertyId,
            'unit_id' => $t->unitId,
            'lease_id' => $t->leaseId,
            'property' => $t->propertyName === null ? null : ['id' => $t->propertyId, 'name' => $t->propertyName],
            'unit' => $t->unitReference === null ? null : ['id' => $t->unitId, 'reference' => $t->unitReference],
            'tenants' => $t->tenants,
            'created_by_user_id' => $t->createdByUserId,
            'created_by' => ['user_id' => $t->createdByUserId, 'name' => $t->createdByName],
            'created_at' => $t->createdAt?->toIso8601String(),
            'lock_version' => $t->lockVersion,
        ];
    }
}
