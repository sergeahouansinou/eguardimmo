<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Http\Resources;

use App\Modules\Incidents\Data\InspectionElementViewData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property InspectionElementViewData $resource
 */
final class InspectionElementResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $e = $this->resource->element;
        $lot = $this->resource->unit;

        return [
            'id' => $e->id,
            'inspection_id' => $e->inspectionId,
            'unit_id' => $e->unitId,
            'unit' => $lot === null ? null : ['id' => $lot->id, 'reference' => $lot->reference, 'property_name' => $lot->propertyName],
            'zone' => $e->zone,
            'element' => $e->element,
            'condition' => $e->condition?->value,
        ];
    }
}
