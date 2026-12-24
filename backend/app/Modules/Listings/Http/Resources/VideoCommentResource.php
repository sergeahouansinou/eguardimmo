<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Resources;

use App\Modules\Listings\Data\VideoCommentData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Commentaire public : prénom et initiale du nom seulement, jamais l'identifiant du compte.
 *
 * @property VideoCommentData $resource
 */
final class VideoCommentResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $c = $this->resource;

        return [
            'id' => $c->id,
            'author' => ['name' => $c->authorName, 'initials' => $c->initials],
            'text' => $c->text,
            'created_at' => $c->createdAt->toIso8601String(),
            'parent_id' => $c->parentId,
            'mine' => $c->mine,
        ];
    }
}
