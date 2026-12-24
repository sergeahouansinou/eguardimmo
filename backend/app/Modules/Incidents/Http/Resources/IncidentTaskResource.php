<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Http\Resources;

use App\Modules\Incidents\Data\IncidentTaskViewData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property IncidentTaskViewData $resource
 */
final class IncidentTaskResource extends JsonResource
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
            'status' => $t->status,
            'due_on' => $t->dueOn,
            'done_on' => $t->doneOn,
            'assignee' => $t->assignee === null ? null : ['id' => $t->assignee->id, 'name' => $t->assignee->name],
        ];
    }
}
