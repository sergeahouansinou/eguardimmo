<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Http\Resources;

use App\Modules\Inspections\Models\InspectionElement;
use App\Modules\Inspections\Models\InspectionElementPhoto;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin InspectionElement
 */
final class ElementResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'inspection_id' => $this->inspection_id,
            'zone' => $this->zone,
            'type' => $this->type,
            'condition' => $this->condition->value,
            'comment' => $this->comment,
            'meter_reading' => $this->meter_reading,
            'photos' => $this->photos->map(fn (InspectionElementPhoto $photo): array => ['id' => $photo->id, 'position' => $photo->position])->all(),
            'position' => $this->position,
            'created_at' => $this->created_at->toIso8601String(),
        ];
    }
}
