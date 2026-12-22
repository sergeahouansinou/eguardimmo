<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Http\Resources;

use App\Modules\Incidents\Data\IncidentDetailData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property IncidentDetailData $resource
 */
final class IncidentDetailResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $d = $this->resource;

        return [
            ...(new IncidentResource($d->incident))->toArray($request),
            'address' => $d->address === null ? null : [
                'line1' => $d->address['line1'],
                'line2' => $d->address['line2'] ?? null,
                'postal_code' => $d->address['postal_code'],
                'city' => $d->address['city'],
                'country' => $d->address['country'],
            ],
            'tasks' => array_map(fn ($t): array => (new IncidentTaskResource($t))->toArray($request), $d->tasks),
        ];
    }
}
