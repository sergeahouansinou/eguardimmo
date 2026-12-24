<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Resources;

use App\Modules\Listings\Data\OrganizationVideoData;
use App\Modules\Listings\Support\VideoRules;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property OrganizationVideoData $resource
 */
final class OrganizationVideoResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $v = $this->resource;

        return [
            'id' => $v->id,
            'ref' => $v->ref,
            'listing_id' => $v->listingId,
            'caption' => $v->caption,
            'duration_seconds' => $v->durationSeconds,
            'size_bytes' => $v->sizeBytes,
            'status' => $v->status->value,
            'poster_url' => $v->hasPoster ? VideoRules::posterUrl($v->ref) : null,
            'video_url' => VideoRules::streamUrl($v->ref),
            'likes' => $v->likes,
            'comments' => $v->comments,
            'saves' => $v->saves,
            'shares' => $v->shares,
            'created_at' => $v->createdAt->toIso8601String(),
        ];
    }
}
