<?php

declare(strict_types=1);

namespace App\Modules\Listings\Queries;

use App\Modules\Identity\Models\User;
use App\Modules\Listings\Data\VideoCommentData;
use App\Modules\Listings\Data\VideoCommentPageData;
use App\Modules\Listings\Models\VideoComment;
use App\Modules\Listings\Support\VideoAuthor;
use Carbon\CarbonImmutable;
use Illuminate\Pagination\Cursor;

/**
 * Commentaires d'une vidéo publiée, du plus ancien au plus récent ; les réponses portent `parent_id` du commentaire racine.
 */
final readonly class VideoComments
{
    public function __construct(private PublicVideos $videos) {}

    public function page(?string $userId, string $ref, int $parPage, ?string $apres): VideoCommentPageData
    {
        $video = $this->videos->published($ref);
        $requete = VideoComment::query()->where('video_id', $video->id);
        $page = (clone $requete)->orderBy('id')->cursorPaginate($parPage, cursor: $apres === null ? null : Cursor::fromEncoded($apres));

        /** @var list<VideoComment> $commentaires */
        $commentaires = array_values($page->items());

        return new VideoCommentPageData($this->views($commentaires, $userId), $page->hasMorePages(), $page->nextCursor()?->encode(), $requete->count());
    }

    /**
     * @param  list<VideoComment>  $commentaires
     * @return list<VideoCommentData>
     */
    public function views(array $commentaires, ?string $userId): array
    {
        $noms = $commentaires === [] ? [] : User::query()->whereIn('id', array_values(array_unique(array_map(fn (VideoComment $c): string => $c->user_id, $commentaires))))->pluck('name', 'id')->all();

        return array_map(function (VideoComment $c) use ($noms, $userId): VideoCommentData {
            $auteur = VideoAuthor::of(isset($noms[$c->user_id]) ? (string) $noms[$c->user_id] : null);

            return new VideoCommentData($c->id, $auteur['name'], $auteur['initials'], $c->body, CarbonImmutable::instance($c->created_at), $c->parent_id, $userId !== null && $c->user_id === $userId);
        }, $commentaires);
    }
}
