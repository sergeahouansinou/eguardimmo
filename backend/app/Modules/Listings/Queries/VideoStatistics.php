<?php

declare(strict_types=1);

namespace App\Modules\Listings\Queries;

use App\Modules\Listings\Data\VideoCounts;
use App\Modules\Listings\Models\VideoComment;
use App\Modules\Listings\Models\VideoLike;
use App\Modules\Listings\Models\VideoSave;
use App\Modules\Listings\Models\VideoShare;
use Illuminate\Database\Eloquent\Builder;

/**
 * Compteurs recomptés sur les lignes (jamais stockés) : un commentaire supprimé ou un compte effacé sort aussitôt du total.
 */
final readonly class VideoStatistics
{
    /**
     * @param  list<string>  $videoIds
     * @return array<string, VideoCounts> par identifiant de vidéo, zéro pour une vidéo sans interaction
     */
    public function for(array $videoIds): array
    {
        if ($videoIds === []) {
            return [];
        }

        $likes = $this->count(VideoLike::query(), $videoIds);
        $comments = $this->count(VideoComment::query(), $videoIds);
        $saves = $this->count(VideoSave::query(), $videoIds);
        $shares = $this->count(VideoShare::query(), $videoIds);
        $resultat = [];

        foreach ($videoIds as $id) {
            $resultat[$id] = new VideoCounts($likes[$id] ?? 0, $comments[$id] ?? 0, $saves[$id] ?? 0, $shares[$id] ?? 0);
        }

        return $resultat;
    }

    /**
     * @template TModel of \Illuminate\Database\Eloquent\Model
     *
     * @param  Builder<TModel>  $requete
     * @param  list<string>  $videoIds
     * @return array<string, int>
     */
    private function count(Builder $requete, array $videoIds): array
    {
        /** @var array<string, int> $nombres */
        $nombres = $requete->whereIn('video_id', $videoIds)->selectRaw('video_id, count(*) as total')->groupBy('video_id')->pluck('total', 'video_id')->map(fn (mixed $n): int => (int) $n)->all();

        return $nombres;
    }
}
