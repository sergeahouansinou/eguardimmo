<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Resources;

use App\Modules\Listings\Data\ListingPhotoData;
use App\Modules\Listings\Support\ListingPhotoRules;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property ListingPhotoData $resource
 */
final class ListingPhotoResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $p = $this->resource;

        return ['id' => $p->id, 'url' => ListingPhotoRules::url($p->listingRef, $p->id), 'position' => $p->position];
    }
}
