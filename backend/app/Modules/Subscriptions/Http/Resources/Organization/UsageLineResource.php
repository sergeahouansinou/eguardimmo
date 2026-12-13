<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Http\Resources\Organization;

use App\Modules\Subscriptions\Data\UsageLineData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property UsageLineData $resource
 */
final class UsageLineResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'feature' => $this->resource->feature,
            'used' => $this->resource->used,
            'limit' => $this->resource->limit,
            'unit' => $this->resource->unit,
        ];
    }
}
