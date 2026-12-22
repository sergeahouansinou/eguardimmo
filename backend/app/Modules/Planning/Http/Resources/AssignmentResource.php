<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Resources;

use App\Modules\Planning\Data\AssignmentViewData;
use App\Modules\Planning\Support\PersonPayload;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property AssignmentViewData $resource
 */
final class AssignmentResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $a = $this->resource;

        return [
            'id' => $a->id,
            'on_date' => $a->onDate,
            'notes' => $a->notes,
            'collaborator' => PersonPayload::of($a->collaborator),
            'assigned_by' => PersonPayload::of($a->assignedBy),
            'service' => ServiceResource::fields($a->service),
            'created_at' => $a->createdAt?->toIso8601String(),
        ];
    }
}
