<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Resources;

use App\Modules\Planning\Data\ServiceViewData;
use App\Modules\Planning\Support\PersonPayload;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property ServiceViewData $resource
 */
final class ServiceResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return self::fields($this->resource);
    }

    /**
     * @return array<string, mixed>
     */
    public static function fields(ServiceViewData $s): array
    {
        return [
            'id' => $s->id,
            'reference' => $s->reference(),
            'name' => $s->name,
            'type' => $s->type->value,
            'status' => $s->status->value,
            'start_time' => $s->startTime,
            'end_time' => $s->endTime,
            'color' => $s->color,
            'is_recurring' => $s->recurrenceDays !== [],
            'recurrence_days' => $s->recurrenceDays,
            'description' => $s->description,
            'assignments_count' => $s->assignmentsCount,
            'created_by' => PersonPayload::of($s->createdBy),
            'published_at' => $s->publishedAt?->toIso8601String(),
            'created_at' => $s->createdAt?->toIso8601String(),
        ];
    }
}
