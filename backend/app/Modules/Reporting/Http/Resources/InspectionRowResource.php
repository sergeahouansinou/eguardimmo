<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Resources;

use App\Modules\Reporting\Data\InspectionRowData;
use App\Modules\Reporting\Support\TenancyShape;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property InspectionRowData $resource
 */
final class InspectionRowResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $ligne = $this->resource;
        $etat = $ligne->inspection;

        return [
            'id' => $etat->id,
            'reference' => $etat->reference,
            'status' => $etat->status->value,
            'kind' => $etat->kind->value,
            'performed_on' => $etat->performedOn,
            'performed_by' => $etat->performedBy->value,
            'recorded_by' => $ligne->recordedBy === null ? null : ['id' => $etat->recordedByUserId, 'name' => $ligne->recordedBy],
            'signatories' => $etat->signatories,
            'elements_count' => $etat->elementsCount,
            'exit_matches_entry' => $etat->exitMatchesEntry,
            'state' => $etat->signatories > 0 ? 'signed' : 'unsigned',
            'published_on' => $etat->publishedOn,
            'lease' => ['id' => $ligne->lease->lease->id, 'reference' => $ligne->lease->lease->reference],
            'tenants' => TenancyShape::parties($ligne->lease->tenants),
            'unit' => TenancyShape::unit($ligne->lease),
        ];
    }
}
