<?php

declare(strict_types=1);

namespace App\Modules\Properties\Http\Resources;

use App\Modules\Properties\Data\UnitPhotoData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property UnitPhotoData $resource
 */
final class UnitPhotoResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->resource->id,
            'caption' => $this->resource->caption,
            'is_cover' => $this->resource->isCover,
            'position' => $this->resource->position,
            'content_type' => $this->resource->contentType,
            'size_bytes' => $this->resource->sizeBytes,
        ];
    }
}
