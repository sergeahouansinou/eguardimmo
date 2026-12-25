<?php

declare(strict_types=1);

namespace App\Modules\Listings\Console;

use App\Modules\Listings\Actions\ScrubStoredVideo;
use App\Modules\Listings\Queries\StoredVideos;
use Illuminate\Console\Command;
use Throwable;

final class ScrubVideosCommand extends Command
{
    protected $signature = 'listings:scrub-videos';

    protected $description = 'Efface les métadonnées (position GPS comprise) des vidéos d\'annonce déjà stockées.';

    public function handle(ScrubStoredVideo $nettoyage, StoredVideos $videos): int
    {
        $nettoyees = 0;
        $echecs = 0;

        foreach ($videos->all() as $video) {
            try {
                $nettoyees += (int) $nettoyage->handle($video);
            } catch (Throwable $erreur) {
                report($erreur);
                $echecs++;
                $this->error("Vidéo {$video->public_ref} non nettoyée : {$erreur->getMessage()}");
            }
        }

        $this->info("{$nettoyees} vidéo(s) nettoyée(s), {$echecs} en échec.");

        return $echecs === 0 ? self::SUCCESS : self::FAILURE;
    }
}
