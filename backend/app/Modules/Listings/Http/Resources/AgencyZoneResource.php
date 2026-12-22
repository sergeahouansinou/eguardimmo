<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Resources;

use App\Modules\Listings\Data\AgencyZoneData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property AgencyZoneData $resource
 */
final class AgencyZoneResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return ['slug' => $this->resource->slug, 'name' => $this->resource->name, 'count' => $this->resource->count];
    }
}
