<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Resources;

use App\Modules\Planning\Data\UnavailabilityViewData;
use App\Modules\Planning\Support\PersonPayload;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property UnavailabilityViewData $resource
 */
final class UnavailabilityResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $u = $this->resource;

        return [
            'id' => $u->id,
            'type' => $u->type->value,
            'start_on' => $u->startOn,
            'end_on' => $u->endOn,
            'days' => $u->days,
            'reason' => $u->reason,
            'is_approved' => $u->isApproved(),
            'collaborator' => PersonPayload::of($u->collaborator),
            'approved_by' => $u->approvedBy === null ? null : PersonPayload::of($u->approvedBy),
            'approved_at' => $u->approvedAt?->toIso8601String(),
            'created_by' => PersonPayload::of($u->createdBy),
            'created_at' => $u->createdAt?->toIso8601String(),
        ];
    }
}
