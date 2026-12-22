<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Resources;

use App\Modules\Listings\Data\VideoReactionData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Nouvel état après un j'aime ou un enregistrement : `active` pour le compte, `count` pour la vidéo.
 *
 * @property VideoReactionData $resource
 */
final class VideoReactionResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return ['active' => $this->resource->active, 'count' => $this->resource->count];
    }
}
