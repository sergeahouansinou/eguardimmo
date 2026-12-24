<?php

declare(strict_types=1);

namespace App\Modules\Listings\Actions;

use App\Modules\Listings\Data\VideoCommentData;
use App\Modules\Listings\Enums\VideoErrorCode;
use App\Modules\Listings\Models\VideoComment;
use App\Modules\Listings\Queries\PublicVideos;
use App\Modules\Listings\Queries\VideoComments;

final readonly class AddVideoComment
{
    public function __construct(
        private PublicVideos $videos,
        private VideoComments $commentaires,
    ) {}

    /**
     * Les réponses n'ont qu'un niveau : répondre à une réponse rattache le commentaire au commentaire racine (le client préfixe « @nom »).
     */
    public function handle(string $userId, string $ref, string $texte, ?string $parentId): VideoCommentData
    {
        $video = $this->videos->published($ref);
        $racine = null;

        if ($parentId !== null) {
            $parent = VideoComment::query()->where('video_id', $video->id)->whereKey($parentId)->first() ?? throw VideoErrorCode::CommentNotFound->problem();
            $racine = $parent->parent_id ?? $parent->id;
        }

        $commentaire = VideoComment::query()->create([
            'video_id' => $video->id,
            'user_id' => $userId,
            'parent_id' => $racine,
            'body' => $texte,
        ]);

        return $this->commentaires->views([$commentaire->refresh()], $userId)[0];
    }
}
