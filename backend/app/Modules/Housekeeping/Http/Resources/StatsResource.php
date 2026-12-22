<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Http\Resources;

use App\Modules\Housekeeping\Data\StatsData;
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
            'date' => $s->date,
            'by_status' => $s->byStatus,
            'by_type' => $s->byType,
            'total' => $s->total,
            'done' => $s->done,
            'completion_rate' => $s->completionRate,
            'done_versus_previous_day' => $s->doneVersusPreviousDay,
            'average_duration_minutes' => $s->averageDurationMinutes,
        ];
    }
}
