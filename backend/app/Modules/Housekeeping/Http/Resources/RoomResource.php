<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Http\Resources;

use App\Modules\Housekeeping\Data\RoomViewData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property RoomViewData $resource
 */
final class RoomResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $r = $this->resource;

        return [
            'unit_id' => $r->unitId,
            'reference' => $r->reference,
            'property' => ['id' => $r->propertyId, 'name' => $r->propertyName],
            'condition' => $r->condition->value,
            'note' => $r->note,
            'last_cleaned_at' => $r->lastCleanedAt?->toIso8601String(),
        ];
    }
}
