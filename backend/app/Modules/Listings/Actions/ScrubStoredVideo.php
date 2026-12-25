<?php

declare(strict_types=1);

namespace App\Modules\Listings\Actions;

use App\Modules\Listings\Models\ListingVideo;
use App\Modules\Listings\Support\VideoRules;
use App\Modules\Listings\Support\VideoScrubber;
use Illuminate\Support\Facades\Storage;
use RuntimeException;

final readonly class ScrubStoredVideo
{
    /**
     * Efface les métadonnées d'une vidéo déjà stockée, sur une copie qui remplace le fichier d'un seul geste. Vrai si le fichier a changé.
     */
    public function handle(ListingVideo $video): bool
    {
        $disque = Storage::disk(VideoRules::DISK);

        if (! $disque->exists($video->path)) {
            return false;
        }

        $copie = sys_get_temp_dir().DIRECTORY_SEPARATOR.'eg-scrub-'.bin2hex(random_bytes(16));
        $depot = $video->path.'.scrub';

        try {
            if (! touch($copie) || ! chmod($copie, 0600)) {
                throw new RuntimeException('Copie de travail impossible à créer.');
            }

            if (file_put_contents($copie, $disque->readStream($video->path)) !== $disque->size($video->path)) {
                throw new RuntimeException('Copie incomplète de la vidéo.');
            }

            $avant = hash_file('sha256', $copie);
            VideoScrubber::scrub($copie, $video->mime_type);

            if (hash_file('sha256', $copie) === $avant) {
                return false;
            }

            $flux = fopen($copie, 'rb');

            if ($flux === false || ! $disque->writeStream($depot, $flux) || ! $disque->move($depot, $video->path)) {
                throw new RuntimeException('Écriture de la vidéo nettoyée impossible.');
            }

            fclose($flux);

            return true;
        } finally {
            @unlink($copie);
            $disque->delete($depot);
        }
    }
}
