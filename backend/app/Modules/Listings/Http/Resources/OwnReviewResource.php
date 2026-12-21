<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Resources;

use App\Modules\Listings\Data\ReviewViewData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * L'avis du compte courant : même forme que l'avis public, avec le statut de modération.
 *
 * @property ReviewViewData $resource
 */
final class OwnReviewResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            ...(new ReviewResource($this->resource))->toArray($request),
            'status' => $this->resource->status->value,
        ];
    }
}
