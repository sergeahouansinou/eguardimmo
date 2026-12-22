<?php

declare(strict_types=1);

namespace App\Modules\Listings\Actions;

use App\Modules\Listings\Enums\VideoErrorCode;
use App\Modules\Listings\Models\VideoComment;
use App\Modules\Listings\Queries\PublicVideos;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

final readonly class DeleteVideoComment
{
    public function __construct(
        private PublicVideos $videos,
        private RecordAudit $audit,
    ) {}

    /**
     * Seul l'auteur supprime son commentaire, même si l'annonce n'est plus publiée ; celui d'un autre compte est introuvable. Le commentaire et ses réponses sont masqués (suppression logique), pas effacés.
     */
    public function handle(string $userId, string $ref, string $commentaireId): void
    {
        $video = $this->videos->owned($ref);
        $commentaire = Str::isUuid($commentaireId) ? VideoComment::query()->where('video_id', $video->id)->where('user_id', $userId)->whereKey($commentaireId)->first() : null;

        if ($commentaire === null) {
            throw VideoErrorCode::CommentNotFound->problem();
        }

        DB::transaction(function () use ($commentaire, $video): void {
            $reponses = VideoComment::query()->where('parent_id', $commentaire->id)->pluck('id')->all();
            VideoComment::query()->whereIn('id', [...$reponses, $commentaire->id])->update(['deleted_at' => now()]);
            $this->audit->handle('listings.video.comment_deleted', subject: $video, metadata: ['comment_id' => $commentaire->id, 'replies' => count($reponses)]);
        });
    }
}
