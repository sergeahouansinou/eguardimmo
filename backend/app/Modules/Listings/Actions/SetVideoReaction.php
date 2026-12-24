<?php

declare(strict_types=1);

namespace App\Modules\Listings\Actions;

use App\Modules\Listings\Data\VideoReactionData;
use App\Modules\Listings\Enums\VideoReaction;
use App\Modules\Listings\Models\VideoLike;
use App\Modules\Listings\Models\VideoSave;
use App\Modules\Listings\Queries\PublicVideos;
use Illuminate\Database\UniqueConstraintViolationException;

final readonly class SetVideoReaction
{
    public function __construct(private PublicVideos $videos) {}

    /**
     * Idempotent dans les deux sens : aimer deux fois ne crée qu'une ligne, retirer un j'aime absent ne change rien. Le compte est celui du compte authentifié, jamais une donnée du client.
     */
    public function handle(string $userId, string $ref, VideoReaction $reaction, bool $actif): VideoReactionData
    {
        $video = $this->videos->published($ref);

        if ($actif) {
            $this->add($reaction, $video->id, $userId);
        } else {
            $this->remove($reaction, $video->id, $userId);
        }

        return new VideoReactionData($actif, $this->count($reaction, $video->id));
    }

    private function add(VideoReaction $reaction, string $videoId, string $userId): void
    {
        $cle = ['video_id' => $videoId, 'user_id' => $userId];

        try {
            match ($reaction) {
                VideoReaction::Like => VideoLike::query()->firstOrCreate($cle),
                VideoReaction::Save => VideoSave::query()->firstOrCreate($cle),
            };
        } catch (UniqueConstraintViolationException) {
            // Une requête concurrente vient de créer la même ligne : le résultat voulu est atteint.
        }
    }

    private function remove(VideoReaction $reaction, string $videoId, string $userId): void
    {
        match ($reaction) {
            VideoReaction::Like => VideoLike::query()->where('video_id', $videoId)->where('user_id', $userId)->delete(),
            VideoReaction::Save => VideoSave::query()->where('video_id', $videoId)->where('user_id', $userId)->delete(),
        };
    }

    private function count(VideoReaction $reaction, string $videoId): int
    {
        return match ($reaction) {
            VideoReaction::Like => VideoLike::query()->where('video_id', $videoId)->count(),
            VideoReaction::Save => VideoSave::query()->where('video_id', $videoId)->count(),
        };
    }
}
