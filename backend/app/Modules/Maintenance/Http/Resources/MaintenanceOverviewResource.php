<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Resources;

use App\Modules\Maintenance\Data\MaintenanceOverviewData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property MaintenanceOverviewData $resource
 */
final class MaintenanceOverviewResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return ['equipment' => $this->resource->equipment, 'plans' => $this->resource->plans, 'interventions' => $this->resource->interventions];
    }
}
