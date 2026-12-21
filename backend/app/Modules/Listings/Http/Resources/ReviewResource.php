<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Resources;

use App\Modules\Listings\Data\ReviewViewData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Avis public : prénom et initiale seulement, jamais l'identifiant du compte ni son statut de modération.
 *
 * @property ReviewViewData $resource
 */
final class ReviewResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $a = $this->resource;

        return [
            'id' => $a->id,
            'author_name' => $a->authorName,
            'rating' => $a->rating,
            'comment' => $a->comment,
            'verified_stay' => $a->verifiedStay,
            'created_at' => $a->createdAt->toIso8601String(),
        ];
    }
}
