<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Resources;

use App\Modules\Planning\Data\TeamStatsData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property TeamStatsData $resource
 */
final class TeamStatsResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $s = $this->resource;

        return [
            'services' => ['total' => $s->servicesTotal, 'published' => $s->servicesPublished, 'draft' => $s->servicesDraft, 'archived' => $s->servicesArchived],
            'assignments' => ['total' => $s->assignmentsTotal, 'in_range' => $s->assignmentsInRange, 'collaborators_active' => $s->collaboratorsActive],
            'unavailabilities' => ['total' => $s->unavailabilitiesTotal, 'pending' => $s->unavailabilitiesPending],
        ];
    }
}
