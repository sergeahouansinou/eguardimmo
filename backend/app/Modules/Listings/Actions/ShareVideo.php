<?php

declare(strict_types=1);

namespace App\Modules\Listings\Actions;

use App\Modules\Listings\Data\VideoShareData;
use App\Modules\Listings\Models\VideoShare;
use App\Modules\Listings\Queries\PublicVideos;
use App\Modules\Listings\Support\VideoRules;
use Illuminate\Database\UniqueConstraintViolationException;

final readonly class ShareVideo
{
    public function __construct(private PublicVideos $videos) {}

    /**
     * Un compte ne compte qu'une fois par vidéo : repartager rend le même lien sans gonfler le compteur.
     */
    public function handle(string $userId, string $ref): VideoShareData
    {
        $video = $this->videos->published($ref);

        try {
            VideoShare::query()->firstOrCreate(['video_id' => $video->id, 'user_id' => $userId]);
        } catch (UniqueConstraintViolationException) {
            // Une requête concurrente vient de compter ce partage.
        }

        return new VideoShareData(VideoRules::shareUrl($video->public_ref), VideoShare::query()->where('video_id', $video->id)->count());
    }
}
