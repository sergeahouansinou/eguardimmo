<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Resources;

use App\Modules\Listings\Data\VideoViewData;
use App\Modules\Listings\Support\VideoRules;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Vidéo du flux public : ni identifiant, ni organisation, ni chemin de fichier ; la ville et le prix viennent de l'annonce.
 *
 * @property VideoViewData $resource
 */
final class VideoResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $v = $this->resource;

        return [
            'ref' => $v->ref,
            'agency' => ['ref' => $v->agencyRef, 'name' => $v->agencyName],
            'listing' => [
                'ref' => $v->listingRef,
                'title' => $v->listingTitle,
                'city' => $v->cityName,
                'price' => ['amount' => $v->priceMinor, 'currency' => $v->currency],
                'price_unit' => $v->priceUnit->value,
                'kind' => $v->kind->value,
            ],
            'caption' => $v->caption,
            'tags' => $v->tags,
            'poster_url' => $v->hasPoster ? VideoRules::posterUrl($v->ref) : null,
            'video_url' => VideoRules::streamUrl($v->ref),
            'duration_seconds' => $v->durationSeconds,
            'likes' => $v->likes,
            'comments' => $v->comments,
            'saves' => $v->saves,
            'shares' => $v->shares,
            'liked' => $v->liked,
            'saved' => $v->saved,
            'mine' => $v->mine,
        ];
    }
}
