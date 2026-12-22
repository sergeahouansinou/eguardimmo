<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Http\Resources;

use App\Modules\Inventory\Data\StatsData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property StatsData $resource
 */
final class StatsResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $s = $this->resource;

        return [
            'total' => $s->total,
            'active' => $s->active,
            'low' => $s->low,
            'value_minor' => $s->valueMinor,
            'currency' => $s->currency,
            'by_category' => $s->byCategory,
            'top_consumed' => $s->topConsumed,
            'lows' => $s->lows,
        ];
    }
}
